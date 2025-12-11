//
//  UserAPI.swift
//  SwiftDemo
//
//  Created by 井良 on 2025/12/1.
//

import Foundation
@preconcurrency import Moya

/// 用户模块网络提供者
final class UserNetwork {
    static let provider = NetworkProviderFactory.createProvider(for: UserAPI.self)
}

/// 用户相关接口
enum UserAPI {
    case getUser(id: Int)
    case updateUser(id: Int, name: String)
    case getUserList(page: Int, pageSize: Int)
}

extension UserAPI: TargetType {
    var baseURL: URL {
        guard let url = URL(string: "https://prd.mocation.cc/api/") else {
            fatalError("Invalid base URL")
        }
        return url
    }
    
    var path: String {
        switch self {
        case .getUser(let id): return "/user/\(id)"
        case .updateUser(let id, _): return "/user/\(id)"
        case .getUserList: return "/users"
        }
    }
    
    var method: Moya.Method {
        switch self {
        case .getUser, .getUserList: return .get
        case .updateUser: return .put
        }
    }
    
    var task: Task {
        switch self {
        case .getUser:
            return .requestPlain
        case .getUserList(let page, let pageSize):
            return .requestParameters(
                parameters: ["page": page, "pageSize": pageSize],
                encoding: URLEncoding.default
            )
        case .updateUser(_, let name):
            return .requestParameters(
                parameters: ["name": name],
                encoding: JSONEncoding.default
            )
        }
    }
    
    var headers: [String: String]? {
        // 使用通用请求头
        return nil
    }
}

