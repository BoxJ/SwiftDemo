//
//  NetworkMonitor.swift
//  SwiftDemo
//
//  Created by 井良 on 2025/12/11.
//

import Foundation
import Alamofire

class NetworkMonitor: @unchecked Sendable {
    static let shared = NetworkMonitor()
    private let reachability = NetworkReachabilityManager()

    var isReachable: Bool { reachability?.isReachable ?? false }

    private init() {
        reachability?.startListening { status in
            switch status {
            case .notReachable:
                print("网络不可用")
            case .reachable(.ethernetOrWiFi):
                print("WiFi 已连接")
            case .reachable(.cellular):
                print("移动数据已连接")
            case .unknown:
                print("网络状态未知")
            }
        }
    }
}
