//
//  ViewController.swift
//  SwiftDemo
//
//  Created by 井良 on 2025/11/25.
//

import UIKit
import Alamofire
import Moya
import RxMoya
import RxSwift

class ViewController: UIViewController {
    
    struct User: Decodable {
    let id: Int
    let name: String
    }
    
    struct LaunchData: Decodable {
        let movieCount: Int64
        let placeCount: Int64
        let place2Count: Int64?
    }
    
    struct LaunchRes: Decodable {
        let code: Int
        let msg: String?
        let data: LaunchData?
    }
    

    let disposeBag = DisposeBag()

    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
        
        // ========== 使用新的模块化 API ==========
        
        // 1. 启动模块 - 不传自定义请求头
        LaunchNetwork.provider.rx.request(.launch())
            .mapModel(LaunchRes.self)
            .subscribe(onSuccess: { launchData in
                print("开屏数据:", launchData.data as Any)
            }, onFailure: { err in
                print("开屏错误:", err.localizedDescription)
            })
            .disposed(by: disposeBag)
        
        // 2. 启动模块 - 传入自定义请求头
        LaunchNetwork.provider.rx.request(.launch(customHeaders: [
            "X-Custom-Header": "custom-value",
            "X-API-Version": "v2",
            "X-User-ID": "12345"
        ])).mapModel(LaunchRes.self)
            .subscribe(onSuccess: { launchData in
                print("开屏数据（带自定义请求头）:", launchData.data as Any)
            }, onFailure: { err in
                print("开屏错误:", err.localizedDescription)
            })
            .disposed(by: disposeBag)
        
//        // 3. 用户模块示例
//        UserNetwork.provider.rx.request(.getUser(id: 1))
//            .mapModel(User.self)
//            .subscribe(onSuccess: { user in
//                print("用户:", user)
//            }, onFailure: { err in
//                print("用户错误:", err.localizedDescription)
//            })
//            .disposed(by: disposeBag)
//        
//        // 4. 认证模块示例
//        AuthNetwork.provider.rx.request(.login(phone: "13800138000", pwd: "123456"))
//            .mapModel(LaunchRes.self) // 这里应该用实际的登录响应类型
//            .subscribe(onSuccess: { response in
//                print("登录成功:", response)
//            }, onFailure: { err in
//                print("登录错误:", err.localizedDescription)
//            })
//            .disposed(by: disposeBag)
        
        
    }


}

