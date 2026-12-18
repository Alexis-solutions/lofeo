//
//  CircleViewController.swift
//  Lofeo
//
//  Created by Anita Barman Lalani on 12/03/26.
//
import UIKit
import Contacts
import FirebaseDatabase
import MessageUI

import ContactsUI


class CircleViewController: BaseViewController , UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, CNContactPickerDelegate{

    @IBOutlet weak var collectionView: UICollectionView!
    @IBOutlet weak var memberCount: UILabel!
    @IBOutlet weak var inviteButton: UIButton!
    @IBOutlet weak var amWatchingBtn: UIButton!
    @IBOutlet weak var watchingMeBtn: UIButton!
    @IBOutlet weak var amWatchingView: UIView!
    @IBOutlet weak var watchingMeView: UIView!
    var ownerPhone: String = ""
    
    
    var watchingMembers: [IWatchThemInfo] = []

       override func viewDidLoad() {
           super.viewDidLoad()

           collectionView.dataSource = self
           collectionView.delegate = self
           
           amWatchingView.isHidden = false
           watchingMeView.isHidden = true
           
           print("I am in Circle View")
           
           UserProfileManager.shared.fetchUserProfile { result in

               switch result {

               case .success(let profile):
                   self.showLoader()
                   self.ownerPhone = profile.userPhone ?? ""
                   self.fetchWatchingMembers()

                   print("Subscription: \(self.ownerPhone)")

               case .failure(let error):

                   print("Profile fetch failed: \(error.localizedDescription)")
               }
           }
           

          
       }
    
    
    
    
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        
//        let item = allData[indexPath.row]
        
        let width = collectionView.frame.width - 60
        return CGSize(width: width, height: 100)
        
    
    }
    
    
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        insetForSectionAt section: Int) -> UIEdgeInsets {
        
        return UIEdgeInsets(top: 10, left: 30, bottom: 10, right: 30)
    }
    
  
    
    func collectionView(
            _ collectionView: UICollectionView,
            numberOfItemsInSection section: Int
        ) -> Int {
            return watchingMembers.count
        }

        func collectionView(
            _ collectionView: UICollectionView,
            cellForItemAt indexPath: IndexPath
        ) -> UICollectionViewCell {
            
            hideLoader()

            let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: "IAmWatchingMemberCell",
                for: indexPath
            ) as! IAmWatchingMemberCell
            
            cell.backgroundColor = .white
            cell.contentView.backgroundColor = .white
            cell.layer.cornerRadius = 20
            cell.layer.masksToBounds = true

            let member = watchingMembers[indexPath.item]
            
            let displayName = member.comName.components(separatedBy: "_").first ?? member.comName

            cell.nameLabel.text = displayName
            
            if watchingMembers.count == 0 {
                memberCount.text = "No members found"
            } else if watchingMembers.count == 1 {
                memberCount.text = "You are watching 1 member"
            } else {
                memberCount.text = "You are watching \(watchingMembers.count) members"
            }
            
            cell.deleteMember.tag = indexPath.item
            
            cell.deleteMember.removeTarget(
                self,
                action: #selector(deleteMemberTapped(_:)),
                for: .touchUpInside
            )

            cell.deleteMember.addTarget(
                self,
                action: #selector(deleteMemberTapped(_:)),
                for: .touchUpInside
            )

            return cell
        }

    
    func collectionView(
        _ collectionView: UICollectionView,
        didSelectItemAt indexPath: IndexPath
    ) {

        let member = watchingMembers[indexPath.item]

        let storyboard = UIStoryboard(name: "Main", bundle: nil)

        let vc = storyboard.instantiateViewController(
            withIdentifier: "MemberDetailsViewController"
        ) as! MemberDetailsViewController

        vc.member = member

        navigationController?.pushViewController(vc, animated: true)
    }
    
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        minimumLineSpacingForSectionAt section: Int) -> CGFloat {
        
        return 20
    }
    
    
 
    
    @IBAction func amWatchingBtnTapped(_ sender: Any) {
        amWatchingView.isHidden = false
        watchingMeView.isHidden = true
    }
    
    @IBAction func watchingMeBtnTapped(_ sender: Any) {
        amWatchingView.isHidden = true
        watchingMeView.isHidden = false
    }
    
    
    @IBAction func inviteButtonTapped(_ sender: UIButton) {
        let vc = storyboard?.instantiateViewController(withIdentifier: "InviteViewController") as! InviteViewController
        navigationController?.pushViewController(vc, animated: true)
    }
    
    
    @objc func deleteMemberTapped(_ sender: UIButton) {

        let index = sender.tag

            guard index < watchingMembers.count else {
                return
            }

            let member = watchingMembers[index]

            let alert = UIAlertController(
                title: "Delete Member",
                message: "Are you sure you want to remove \(member.comName)?",
                preferredStyle: .alert
            )

            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))

            alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { _ in

                self.deleteMemberFromFirebase(member: member)

            })

            present(alert, animated: true)
        }
    
    
   
    func deleteMemberFromFirebase(member: IWatchThemInfo) {

        guard !member.firebaseKey.isEmpty else {
            print("Firebase key is missing")
            return
        }


        let ref = Database.database().reference()
            .child("UserRelationships")
            .child(ownerPhone)
            .child("IWatchThem")
            .child(member.firebaseKey)

        ref.removeValue { error, _ in

            if let error = error {
                print("Delete failed: \(error.localizedDescription)")
                return
            }

            DispatchQueue.main.async {

                self.watchingMembers.removeAll {
                    $0.firebaseKey == member.firebaseKey
                }

                self.collectionView.reloadData()

                self.updateMemberCount()

                print("Member deleted successfully")
            }
        }
    }
    
    func updateMemberCount() {

        let count = watchingMembers.count

        if count == 0 {
            memberCount.text = "No members found"
        } else if count == 1 {
            memberCount.text = "You are watching 1 member"
        } else {
            memberCount.text = "You are watching \(count) members"
        }
    }

    
    func fetchWatchingMembers() {
         let phone = ownerPhone.trimmingCharacters(in: .whitespacesAndNewlines)

           guard !phone.isEmpty else {
               print("ERROR: Owner phone is empty")
               return
           }

           let invalidCharacters = CharacterSet(charactersIn: ".#$[]")

           guard phone.rangeOfCharacter(from: invalidCharacters) == nil else {
               print("ERROR: Invalid Firebase path: \(phone)")
               return
           }
        

        let ref = Database.database().reference()
               .child("UserRelationships")
               .child(phone)
               .child("IWatchThem")

        ref.observe(.value) { [weak self] snapshot in

            guard let self = self else { return }

            var members: [IWatchThemInfo] = []

            for child in snapshot.children {

                guard let childSnapshot = child as? DataSnapshot,
                      let data = childSnapshot.value as? [String: Any] else {
                    continue
                }

                let member = IWatchThemInfo(
                    comName: data["comName"] as? String ?? "",
                    comPhoneNumber: data["comPhoneNumber"] as? String ?? "",
                    deviceId: data["deviceId"] as? String ?? "",
                    firebaseKey: childSnapshot.key,
                    syncStatus: data["syncStatus"] as? String ?? "confirmed"
                )
                print("Anitaaaa",member)
                members.append(member)
            }

            self.watchingMembers = members
            self.collectionView.reloadData()
        }
    }

    
   

    
}
        
        
      
