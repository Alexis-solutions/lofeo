//
//  SoSViewController.swift
//  Lofeo
//
//  Created by Anita Barman Lalani on 12/03/26.
//
import UIKit
import FirebaseDatabase
import FirebaseAuth

class SoSViewController: BaseViewController {


    @IBOutlet weak var timerLabel: UILabel!
    @IBOutlet weak var callNowButton: UIButton!
    var sosNumber = ""
    
    
    var seconds = 10
    var timer: Timer?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        fetchSOSNumber()
//    stackView.setCustomSpacing(60, after: timerLabel)
       
//        startCountdown()
        callNowButton.layer.cornerRadius = callNowButton.frame.height / 2
        callNowButton.clipsToBounds = true
        
        UserProfileManager.shared.fetchUserProfile { result in

            switch result {

            case .success(let profile):

                self.sosNumber = profile.sosPhone

            case .failure(let error):

                print("Error: \(error.localizedDescription)")
            }
        }
        

        
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: false)
       
    }
    


    @IBAction func callNowTapped(_ sender: UIButton) {
            timer?.invalidate()
        startCountdown()
//            callSOS()
        }

      
    
    func callSOS() {
      
        guard let url = URL(string: "tel://\(sosNumber)") else { return }
            
            if UIApplication.shared.canOpenURL(url) {
                UIApplication.shared.open(url, options: [:]) { success in
                    if success {
                        print("Call initiated successfully")
                    } else {
                        print("Call failed to initiate")
                    }
                }
            }
    }
    
    func startCountdown() {
        timerLabel.text = "Tap to start you have \(seconds) seconds to cancel."

            timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                self.seconds -= 1
                self.timerLabel.text = "Tap to start you have \(self.seconds) seconds to cancel."

                if self.seconds == 0 {
                    self.timer?.invalidate()
                    self.callSOS()
                }
            }
        }
    
    func fetchSOSNumber() {

        guard let email = Auth.auth().currentUser?.email else {
            print("User email not found")
            return
        }

        let dbEmail = email.replacingOccurrences(
            of: ".",
            with: "*"
        )

        let ref = Database.database().reference()
            .child("UserDB")
            .child(dbEmail)

        ref.child("sos_phone").observeSingleEvent(
            of: .value
        ) { snapshot in

            if let sosNumber = snapshot.value as? String {
                print("SOS Number: \(sosNumber)")

                // Assign to your label or variable
                // self.sosNumberLabel.text = sosNumber

            } else {
                print("SOS number not found")
            }
        }
    }
    
}
