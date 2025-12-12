//
//  AuthAPI.swift
//  SwiftDemo
//
//  Created by 井良 on 2025/12/1.
//

import Foundation
@preconcurrency import Moya

/// 认证模块网络提供者
final class AuthNetwork {
    static let provider = NetworkProviderFactory.createProvider(for: AuthAPI.self)
}

/// 认证相关接口
enum AuthAPI {
    case login(phone: String, pwd: String)
    case logout
    case refreshToken(token: String)
}

extension AuthAPI: TargetType {
    var baseURL: URL {
        guard let url = URL(string: "https://prd.mocation.cc/api/") else {
            fatalError("Invalid base URL")
        }
        return url
    }
    
    var path: String {
        switch self {
        case .login: return "/login"
        case .logout: return "/logout"
        case .refreshToken: return "/refresh"
        }
    }
    
    var method: Moya.Method {
        switch self {
        case .login, .logout, .refreshToken: return .post
        }
    }
    
    var task: Task {
        switch self {
        case .login(let phone, let pwd):
            return .requestParameters(
                parameters: ["phone": phone, "pwd": pwd],
                encoding: JSONEncoding.default
            )
        case .logout:
            return .requestPlain
        case .refreshToken(let token):
            return .requestParameters(
                parameters: ["token": token],
                encoding: JSONEncoding.default
            )
        }
    }
    
    var headers: [String: String]? {
        // 使用通用请求头
        return nil
    }
}

