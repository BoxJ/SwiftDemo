//
//  SimpleNetwork.swift
//  SwiftDemo
//
//  Created by 井良 on 2025/12/1.
//

import Foundation
@preconcurrency import Moya
import RxSwift

/// Token 管理器，使用线程安全的方式存储 token
/// 使用 DispatchQueue 保证线程安全，支持同步访问（适合 Moya 的 prepare 方法）
final class TokenManager: @unchecked Sendable {
    static let shared = TokenManager()
    
    private let queue = DispatchQueue(label: "com.swiftdemo.tokenmanager", attributes: .concurrent)
    private var _token: String?
    private var _tokenExpiryDate: Date?

    private init() {}
    
    /// 更新 token
    /// - Parameter newToken: 新的 token 字符串
    func updateToken(_ newToken: String?) {
        queue.async(flags: .barrier) {
            self._token = newToken
        }
    }
    
    /// 更新 token 和过期时间
    /// - Parameters:
    ///   - newToken: 新的 token 字符串
    ///   - expiryDate: token 过期时间
    func updateToken(_ newToken: String?, expiryDate: Date?) {
        queue.async(flags: .barrier) {
            self._token = newToken
            self._tokenExpiryDate = expiryDate
        }
    }

    /// 获取当前 token（同步方法，适合在同步上下文中调用）
    /// - Returns: token 字符串，如果已过期或不存在则返回 nil
    func getToken() -> String? {
        return queue.sync {
            // 检查 token 是否过期
            if let expiry = _tokenExpiryDate, expiry < Date() {
                _token = nil
                _tokenExpiryDate = nil
                return nil
            }
            return _token
        }
    }
    
    /// 清除 token
    func clearToken() {
        queue.async(flags: .barrier) {
            self._token = nil
            self._tokenExpiryDate = nil
        }
    }
}

final class HeaderPlugin: PluginType {
    
    func prepare(_ request: URLRequest, target: TargetType) -> URLRequest {
        var req = request

        // 1. 先设置接口特定的请求头（如果接口定义了的话）
        if let targetHeaders = target.headers {
            for (key, value) in targetHeaders {
                req.setValue(value, forHTTPHeaderField: key)
            }
        }

        // 2. 追加通用请求头（只在接口没有设置该请求头时才添加）
        // 这样接口特定的请求头优先级更高，可以覆盖通用请求头
        
        // Content-Type：如果接口没有设置，则使用默认值
        if req.value(forHTTPHeaderField: "Content-Type") == nil {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        
        // Platform：如果接口没有设置，则添加
        if req.value(forHTTPHeaderField: "Platform") == nil {
            req.setValue("iOS", forHTTPHeaderField: "Platform")
        }
        
        // 版本信息：如果接口没有设置，则添加
        if req.value(forHTTPHeaderField: "App-Version") == nil,
           let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
            req.setValue(version, forHTTPHeaderField: "App-Version")
        }

        // Authorization：如果接口没有设置，则添加 token
        if req.value(forHTTPHeaderField: "Authorization") == nil {
            let token = TokenManager.shared.getToken()
            if let t = token {
                req.setValue("Bearer \(t)", forHTTPHeaderField: "Authorization")
            }
        }

        return req
    }
}

/// 网络提供者工厂，支持多个 TargetType
/// 统一管理所有模块的网络配置
final class NetworkProviderFactory {
    /// 创建通用的 MoyaProvider，支持任意 TargetType
    /// - Parameter type: TargetType 类型
    /// - Returns: 配置好的 MoyaProvider
    static func createProvider<T: TargetType>(for type: T.Type) -> MoyaProvider<T> {
        let endpointClosure: @Sendable (T) -> Endpoint = { target in
            let defaultEndpoint = MoyaProvider.defaultEndpointMapping(for: target)
            return defaultEndpoint
        }
        return MoyaProvider<T>(
            endpointClosure: endpointClosure,
            plugins: {
                var ps: [PluginType] = [HeaderPlugin()]
                #if DEBUG
                ps.append(NetworkLoggerPlugin(configuration: .init(logOptions: .verbose)))
                #endif
                return ps
            }()
        )
//        return MoyaProvider<T>(
//            endpointClosure: endpointClosure,
//            plugins: [
//                HeaderPlugin(),
//                NetworkLoggerPlugin(configuration: .init(logOptions: .verbose))
//            ]
//        )
    }
}

extension PrimitiveSequence where Trait == SingleTrait, Element == Response {
    /// 将 Response 映射为指定类型的模型
    /// - Parameter type: 要解码的类型
    /// - Returns: Single 序列，包含解码后的模型或错误
    func mapModel<T: Decodable>(_ type: T.Type) -> Single<T> {
        return flatMap { response -> Single<T> in
            // 检查 HTTP 状态码
            guard (200...299).contains(response.statusCode) else {
                let error = NSError(
                    domain: "NetworkError",
                    code: response.statusCode,
                    userInfo: [NSLocalizedDescriptionKey: "HTTP Error: \(response.statusCode)"]
                )
                return .error(error)
            }
            
            // 检查响应数据是否为空
            guard !response.data.isEmpty else {
                let error = NSError(
                    domain: "NetworkError",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "Empty response data"]
                )
                return .error(error)
            }
            
            // 解码 JSON
            do {
                let decoder = JSONDecoder()
                // 可以在这里配置 decoder 的日期解码策略等
                // decoder.dateDecodingStrategy = .iso8601
                let model = try decoder.decode(T.self, from: response.data)
                return .just(model)
            } catch let decodingError {
                // 提供更详细的错误信息
                let error = NSError(
                    domain: "DecodingError",
                    code: -2,
                    userInfo: [
                        NSLocalizedDescriptionKey: "Failed to decode response: \(decodingError.localizedDescription)",
                        NSUnderlyingErrorKey: decodingError
                    ]
                )
                return .error(error)
            }
        }
    }
}
