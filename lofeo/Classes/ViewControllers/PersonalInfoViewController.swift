//
//  PersonalInfoViewController.swift
//  Lofeo
//
//  Created by Anita Barman Lalani on 18/12/26.
//

import UIKit

class PersonalInfoViewController: BaseViewController {
    
    @IBOutlet weak var userName: UILabel!
    @IBOutlet weak var userPhone: UILabel!
    
    @IBOutlet weak var userEmail: UILabel!
    
    @IBOutlet weak var latitude: UILabel!
    
    @IBOutlet weak var Longitude: UILabel!
    
    @IBOutlet weak var deleteUserBtn: UIButton!
    override func viewDidLoad() {
        super.viewDidLoad()
        loadUserProfile()
    }
    
    
    
    @IBAction func deleteUserBtnTapped(_ sender: Any) {
    }
    
    
    private func loadUserProfile() {
        showLoader()
        
        UserProfileManager.shared.fetchUserProfile { result in

            switch result {

            case .success(let profile):
                
                self.hideLoader()
                
                self.userName.text = profile.username ?? "unkown"
                self.userPhone.text = profile.userPhone ?? ""
                self.userEmail.text = profile.email ?? ""

                print("Username1: \(profile.username ?? "")")
                print("Email2: \(profile.email ?? "")")
                print("Phone: \(profile.userPhone ?? "")")
                print("SOS Number: \(profile.sosPhone ?? "")")

                print("Subscription: \(profile.subscriptionType ?? "")")

            case .failure(let error):

                print("Profile fetch failed: \(error.localizedDescription)")
            }
        }
    }
    
    
}
