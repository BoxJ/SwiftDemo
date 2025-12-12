//
//  LaunchAPI.swift
//  SwiftDemo
//
//  Created by 井良 on 2025/12/1.
//

import Foundation
@preconcurrency import Moya

/// 启动模块网络提供者
final class LaunchNetwork {
    static let provider = NetworkProviderFactory.createProvider(for: LaunchAPI.self)
}

/// 启动相关接口
enum LaunchAPI {
    case launch(customHeaders: [String: String]? = nil)
    case checkUpdate
}

extension LaunchAPI: TargetType {
    var baseURL: URL {
        guard let url = URL(string: "https://prd.mocation.cc/api/") else {
            fatalError("Invalid base URL")
        }
        return url
    }
    
    var path: String {
        switch self {
        case .launch: return "coopen/data"
        case .checkUpdate: return "/update/check"
        }
    }
    
    var method: Moya.Method {
        switch self {
        case .launch, .checkUpdate: return .get
        }
    }
    
    var task: Task {
        return .requestPlain
    }
    
    var headers: [String: String]? {
        switch self {
        case .launch(let customHeaders):
            // 返回外部传入的自定义请求头（如果提供了的话）
            // 通用请求头会自动追加，如果键冲突，接口特定的请求头优先级更高
            return customHeaders
        case .checkUpdate:
            return nil
        }
    }
}


