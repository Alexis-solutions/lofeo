//
//  NotificationViewController.swift
//  Lofeo
//
//  Created by Anita Barman Lalani on 02/12/26.
//


import UIKit

class NotificationViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: false)
    }
}
