//
//  InviteViewController.swift
//  lofeo
//
//  Created by Anita Barman Lalani on 26/10/26.
//

import UIKit
import FirebaseDatabase
import Contacts
import MessageUI
import ContactsUI

class InviteViewController: BaseViewController, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, CNContactPickerDelegate,MFMessageComposeViewControllerDelegate, UISearchBarDelegate{
    
    
    @IBOutlet weak var phoneBtn: UIButton!
    @IBOutlet weak var watchBtn: UIButton!
    @IBOutlet weak var phoneView: UIView!
    @IBOutlet weak var watchView: UIView!
    @IBOutlet weak var inputWatchName: UITextField!
    @IBOutlet weak var inputWatchImei: UITextField!
    @IBOutlet weak var sendInviteButton: UIButton!
    @IBOutlet weak var searchBar: UISearchBar!
    
    @IBOutlet weak var contactCollectionView: UICollectionView!

       private let contactStore = CNContactStore()
    var contacts: [Member] = []
    var filteredContacts: [Member] = []
    var selectedContacts: [Member] = []
    var isSearching = false
    private var isRefreshingSession = false
    var userPhone: String = ""
    var userName: String = ""
       
    
    private var userRelationship = UserRelationships()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        UserProfileManager.shared.fetchUserProfile { [weak self] result in

                DispatchQueue.main.async {

                    guard let self = self else { return }

                    switch result {

                    case .success(let profile):
                        self.userPhone = profile.userPhone ?? ""
                        self.userName = profile.username ?? ""

                    case .failure(let error):
                        print("Profile error: \(error.localizedDescription)")
                    }
                }
            }
        
        footer.isHidden = true
        searchBar.delegate = self
    
        phoneBtn.backgroundColor = .white
        watchBtn.backgroundColor = .clear
         phoneView.isHidden = false
        watchView.isHidden = true
        
        let tapGesture = UITapGestureRecognizer(
               target: self,
               action: #selector(dismissKeyboard)
           )
           tapGesture.cancelsTouchesInView = false
           view.addGestureRecognizer(tapGesture)
        
        contactCollectionView.dataSource = self
        contactCollectionView.delegate = self
        
        
        
        checkContactPermission()
        
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
    }
    
    
    @objc func dismissKeyboard() {
        view.endEditing(true)
    }
    
    @objc func keyboardWillShow(notification: NSNotification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }

          let keyboardHeight = keyboardFrame.height
          let bottomSafeArea = view.safeAreaInsets.bottom

          let adjustedHeight = keyboardHeight - bottomSafeArea


      
    }
    
    
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {

        let width = collectionView.frame.width - 60
        print("width ", width)
        return CGSize(width: width, height: 90)
        
    }
    
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        insetForSectionAt section: Int) -> UIEdgeInsets {
        
        return UIEdgeInsets(top: 10, left: 30, bottom: 10, right: 30)
    }
    

    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return filteredContacts.count
    }
    
    func collectionView(
        _ collectionView: UICollectionView,
        cellForItemAt indexPath: IndexPath
    ) -> UICollectionViewCell {

        let member = filteredContacts[indexPath.item]

        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: "ContactCell",
            for: indexPath
        ) as! ContactCell

        cell.backgroundColor = .white
        cell.contentView.backgroundColor = .white
        cell.layer.cornerRadius = 20
        cell.layer.masksToBounds = true

        cell.nameLabel.text = member.name
        cell.phoneLabel.text = member.phone

        cell.checkButton.setImage(
            UIImage(systemName: "square"),
            for: .normal
        )

        cell.checkButton.setImage(
            UIImage(systemName: "checkmark.square.fill"),
            for: .selected
        )
        cell.checkButton.tintColor = .deepForest
        
        
        let isSelected = selectedContacts.contains {
                normalizePhone($0.phone) == normalizePhone(member.phone)
            }

            cell.checkButton.isSelected = isSelected
            cell.checkButton.tag = indexPath.item

            cell.checkButton.removeTarget(
                self,
                action: #selector(checkTapped(_:)),
                for: .touchUpInside
            )

            cell.checkButton.addTarget(
                self,
                action: #selector(checkTapped(_:)),
                for: .touchUpInside
            )
        

        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        minimumLineSpacingForSectionAt section: Int) -> CGFloat {
        
        return 20
    }
    
    private func normalizePhone(_ phone: String) -> String {
        return phone.filter { $0.isNumber }
    }
    
    @objc private func checkTapped(_ sender: UIButton) {

        let index = sender.tag

        guard index < filteredContacts.count else { return }

        let member = filteredContacts[index]

        let phone = normalizePhone(member.phone)

        if let selectedIndex = selectedContacts.firstIndex(where: {
            normalizePhone($0.phone) == phone
        }) {

            // Unselect contact
            selectedContacts.remove(at: selectedIndex)

        } else {

            // Select contact
            selectedContacts.append(member)
        }

        contactCollectionView.reloadItems(
            at: [IndexPath(item: index, section: 0)]
        )

        print("Selected contacts: \(selectedContacts.count)")
    }
    
    
    
    @IBAction func phoneBtnTapped(_ sender: Any) {
        phoneView.isHidden = false
            watchView.isHidden = true
        phoneBtn.backgroundColor = .white
           watchBtn.backgroundColor = .clear
    }
    
    @IBAction func watchBtnTapped(_ sender: Any) {
        phoneView.isHidden = true
        watchView.isHidden = false
        watchBtn.backgroundColor = .white
            phoneBtn.backgroundColor = .clear
    }
    
    private func requestSMSPermissionIfNeeded() {

        guard MFMessageComposeViewController.canSendText() else {
            showAlert(
                title: "SMS Unavailable",
                message: "This device cannot send SMS messages."
            )
            return
        }

        inviteSelectedContacts()
    }
    
    func messageComposeViewController(
        _ controller: MFMessageComposeViewController,
        didFinishWith result: MessageComposeResult
    ) {

        controller.dismiss(animated: true) { [weak self] in

            guard let self = self else { return }

            switch result {

            case .sent:

                print("Invitation SMS submitted successfully")

                self.pushInviteUpdates()

            case .cancelled:

                print("Invitation cancelled")

            case .failed:

                self.showAlert(
                    title: "SMS Failed",
                    message: "Unable to send invitation."
                )

            @unknown default:
                break
            }
        }
    }
    
    private func pushInviteUpdates() {

        guard !selectedContacts.isEmpty else {
            showAlert(
                title: "No Contacts",
                message: "No contacts selected."
            )
            return
        }

        let ownerPhone = userPhone.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !ownerPhone.isEmpty else {
            showAlert(
                title: "Profile Missing",
                message: "User phone number is missing."
            )
            return
        }

        let ref = Database.database().reference()

        var firebaseUpdates: [String: Any] = [:]

        let timestamp = Int(Date().timeIntervalSince1970 * 1000)

        var addedCount = 0

        for contact in selectedContacts {

            // Normalize recipient phone
            let recipientPhone = firebasePhoneKey(contact.phone)

            guard !recipientPhone.isEmpty else {
                continue
            }

            // Generate Firebase recipient key
            let recipientKey = CircleMemberKeys.phoneKey(recipientPhone)

            // Create invitation information
            let inviteInfo: [String: Any] = [
                "comName": contact.name,
                "comPhoneNumber": recipientPhone,
                "comInviteStatus": "pending"
            ]

            // Save relationship
            let relationshipPath =
                "UserRelationships/\(ownerPhone)/TheyWatchMe/\(recipientKey)"

            firebaseUpdates[relationshipPath] = inviteInfo

            // Create notification
            let notificationID = UUID().uuidString

            let notification: [String: Any] = [
                "id": notificationID,
                "title": userName.isEmpty ? "WatchMe Request" : userName,
                "message": "Invited you to watch me",
                "timestamp": timestamp,
                "type": "REQUEST",
                "isInvite": true,
                "senderPhone": ownerPhone
            ]

            // Save notification
            let alertPath = "alertsDB/\(recipientPhone)/\(notificationID)"

            firebaseUpdates[alertPath] = notification

            addedCount += 1
        }

        guard addedCount > 0 else {
            showAlert(
                title: "No Invites",
                message: "No valid phone numbers found."
            )
            return
        }

        // Update Firebase
        ref.updateChildValues(firebaseUpdates) { error, _ in

            DispatchQueue.main.async {

                if let error = error {

                    print("Firebase invitation error: \(error.localizedDescription)")

                    self.showAlert(
                        title: "Invitation Error",
                        message: error.localizedDescription
                    )

                } else {

                    print("Invitations saved successfully")

                    self.showAlert(
                        title: "Success",
                        message: "\(addedCount) invitation(s) saved successfully."
                    )

                    self.selectedContacts.removeAll()
                    self.contactCollectionView.reloadData()

                    self.sendInviteButton.isEnabled = true
                }
            }
        }
    }
    
    private func firebasePhoneKey(_ phone: String) -> String {
        return phone.filter { $0.isNumber }
    }
    
    private func inviteSelectedContacts() {

        // 1. Check selected contacts
        guard !selectedContacts.isEmpty else {
            showAlert(
                title: "No Contacts Selected",
                message: "Select at least one contact to invite."
            )
            return
        }

        // 2. Check logged-in user's phone number
        withUserPhoneLoaded { [weak self] in

            guard let self = self else { return }

            // 3. Check SMS availability
            guard MFMessageComposeViewController.canSendText() else {
                self.showAlert(
                    title: "SMS Unavailable",
                    message: "This device cannot send SMS."
                )
                return
            }

            // 4. Prepare recipients
            let recipients = self.selectedContacts.map {
                $0.phone
            }

            // 5. Open Messages composer
            let composer = MFMessageComposeViewController()

            composer.messageComposeDelegate = self
            composer.recipients = recipients

            composer.body = """
            Hi, I have invited you to join my safety circle on Lofeo.
            """

            self.present(composer, animated: true)
        }
    }
    
    
    @IBAction private func addWatchMember() {
        let imei = inputWatchImei.text?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        let enteredName = inputWatchName.text?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        let displayName = CircleMemberKeys.displayWatchName(enteredName)

        // Validate watch name
        guard !enteredName.isEmpty else {
            showAlert(
                title: "Watch name required",
                message: "Enter the watch user's name."
            )
            return
        }

        // Validate IMEI: 14–20 numeric digits
        guard imei.range(
            of: #"^\d{14,20}$"#,
            options: .regularExpression
        ) != nil else {
            showAlert(
                title: "Watch name required",
                message: "Enter the watch user's name."
            )
            return
        }

        let deviceId = CircleMemberKeys.watchDeviceId(imei)
        let watchKey = CircleMemberKeys.watchKey(imei)

//        let ownerPhone = userInfo.user_phone
//
//        guard !ownerPhone.trimmingCharacters(
//            in: .whitespacesAndNewlines
//        ).isEmpty else {
//            showAlert(
//                title: "Watch name required",
//                message: "Enter the watch user's name."
//            )
//            return
//        }
//
//        // Prevent duplicates
//        if userRelationship.IWatchThem[watchKey] != nil {
//            showAlert(
//                title: "Watch name required",
//                message: "Enter the watch user's name."
//            )
//            return
//        }
        let ownerPhone = "9342225968"

        let defaultSettings = WatchSettingsConfig.defaultSettings()

        let watchInfo = IWatchThemInfo(
            comName: displayName,
            comPhoneNumber: imei,
            deviceId: deviceId,
            firebaseKey: watchKey,
            syncStatus: "pending"
        )

        let relationshipPath =
            "UserRelationships/\(ownerPhone)/IWatchThem/\(watchKey)"

        let updates: [String: Any] = [
            "UserRelationships/\(ownerPhone)/IWatchThem/\(watchKey)": [
                "comName": displayName,
                "comPhoneNumber": imei,
                "deviceId": deviceId,
                "firebaseKey": watchKey,
                "syncStatus": "pending"
            ],
            "UserLoc/\(deviceId)/label": displayName,
            "WatchSettings/\(deviceId)": defaultSettings.toDictionary(),
            "WatchSettingsRequests/\(deviceId)/latest": [
                "deviceId": deviceId,
                "firebaseKey": watchKey,
                "settings": defaultSettings.toDictionary(),
                "action": "initial_watch_settings",
                "status": "pending",
                "requestedAt": Int64(Date().timeIntervalSince1970 * 1000),
                "requestedBy": ownerPhone
            ]
        ]

        // Update local relationship state
        var updatedMembers = userRelationship.IWatchThem
        updatedMembers[watchKey] = watchInfo

        userRelationship.IWatchThem = updatedMembers

        saveUserRelationship(userRelationship)

        WatchApiClient.saveWatchImei(imei)

//        btnInvite.isEnabled = false

        let alert = UIAlertController(
            title: nil,
            message: "Adding watch…",
            preferredStyle: .alert
        )
        present(alert, animated: true)

        Task { [weak self] in
            guard let self = self else { return }

            // Firebase and backend operations run concurrently
            async let firebaseResult: Void = self.writeWatchFirebasePaths(
                updates
            )

            async let backendResult: Void = self.registerWatchWithBackend(
                imei: imei,
                ownerPhone: ownerPhone,
                deviceId: deviceId,
                watchKey: watchKey,
                displayName: displayName,
                settings: defaultSettings.toDictionary()
            )

            var confirmed = false

            do {
                try await firebaseResult
                try await backendResult

                // Both operations succeeded; confirm Firebase status
                try await self.setFirebaseValue(
                    "UserRelationships/\(ownerPhone)/IWatchThem/\(watchKey)/syncStatus",
                    value: "confirmed"
                )

                confirmed = true

            } catch {
                print("Watch registration/synchronization pending:", error)

                // The initial Firebase write may already have succeeded.
                // Keep syncStatus as pending until synchronization completes.
            }

            if confirmed {
                var confirmedMembers = self.userRelationship.IWatchThem

                var confirmedWatchInfo = watchInfo
                confirmedWatchInfo.syncStatus = "confirmed"
                confirmedMembers[watchKey] = confirmedWatchInfo

                self.userRelationship.IWatchThem = confirmedMembers
                self.saveUserRelationship(self.userRelationship)
            }

            await MainActor.run {
                alert.dismiss(animated: true) {
//                    self.btnInvite.isEnabled = true

                    let profileChanged =
                        UserProfileMode.markWatchingOthers(self)

                    self.completeRelationshipChange(
                        message: confirmed
                               ? "Watch added to circle"
                               : "Watch added and pending synchronization",
                           profileChanged: profileChanged
                    )
                }
            }
        }
    }
    
    
    private func withUserPhoneLoaded(
        action: @escaping () -> Void
    ) {

        // Check whether phone number is already available
        if !userPhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            action()
            return
        }

        // Prevent multiple profile requests
        if isRefreshingSession {
            showAlert(
                title: "Loading Profile",
                message: "Please try again."
            )
            return
        }

        isRefreshingSession = true
        sendInviteButton.isEnabled = false

        UserProfileManager.shared.fetchUserProfile { [weak self] result in

            guard let self = self else { return }

            DispatchQueue.main.async {

                self.isRefreshingSession = false
                self.sendInviteButton.isEnabled = true

                switch result {

                case .success(let profile):

                    let phone = profile.userPhone?
                        .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

                    guard !phone.isEmpty else {
                        self.showAlert(
                            title: "Profile Missing",
                            message: "Please sign out and sign in again."
                        )
                        return
                    }

                    self.userPhone = phone

                    // Execute requested action
                    action()

                case .failure(let error):

                    self.showAlert(
                        title: "Profile Error",
                        message: error.localizedDescription
                    )
                }
            }
        }
    }
    
    
    private func checkContactPermission() {
            switch CNContactStore.authorizationStatus(for: .contacts) {

            case .authorized:
                fetchContacts()

            case .notDetermined:
                contactStore.requestAccess(for: .contacts) {
                    [weak self] granted, error in

                    DispatchQueue.main.async {
                        if granted {
                            self?.fetchContacts()
                        } else {
                            self?.showAlert(
                                title: "Nothin", message: "Please allow contact access to view your contacts."
                            )
                        }
                    }
                }

            case .denied, .restricted:
                showAlert(
                    title: "Nothing", message: "Please enable contact access in Settings."
                )

            @unknown default:
                break
            }
        }

       
    
    private func fetchContacts() {
        showLoader()

        DispatchQueue.global(qos: .userInitiated).async {

            let keysToFetch: [CNKeyDescriptor] = [
                CNContactFormatter.descriptorForRequiredKeys(for: .fullName),
                CNContactPhoneNumbersKey as CNKeyDescriptor,
                CNContactIdentifierKey as CNKeyDescriptor
            ]

            let request = CNContactFetchRequest(keysToFetch: keysToFetch)

            var fetchedMembers: [Member] = []

            do {
                try self.contactStore.enumerateContacts(with: request) {
                    contact, _ in

                    let name = CNContactFormatter.string(
                        from: contact,
                        style: .fullName
                    ) ?? "Unknown"

                    for phoneNumber in contact.phoneNumbers {
                        fetchedMembers.append(
                            Member(
                                name: name,
                                phone: phoneNumber.value.stringValue
                            )
                        )
                    }
                }

                DispatchQueue.main.async {

                    // Main contact list
                    self.contacts = fetchedMembers

                    // Initially display ALL contacts
                    self.filteredContacts = fetchedMembers

                    self.contactCollectionView.reloadData()

                    self.hideLoader()
                }

            } catch {
                DispatchQueue.main.async {
                    self.hideLoader()
                    self.showAlert(
                        title: "Error",
                        message: "Unable to load contacts: \(error.localizedDescription)"
                    )
                }
            }
        }
    }
    
    private func completeRelationshipChange(
        message: String,
        profileChanged: Bool
    ) {
        showAlert(title: "Lofeo", message: message)

        if profileChanged {
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            let permissionVC = storyboard.instantiateViewController(
                withIdentifier: "PermissionSetupViewController"
            )

            navigationController?.setViewControllers(
                [permissionVC],
                animated: true
            )
        } else {
            navigationController?.popViewController(animated: true)
        }
    }
    
    private func saveUserRelationship(
        _ userRelationship: UserRelationships
    ) {
        do {
            let data = try JSONEncoder().encode(userRelationship)
            UserDefaults.standard.set(
                data,
                forKey: "UserRelationships"
            )
        } catch {
            print("Failed to save user relationships:", error)
        }
    }
    
    private func watchSettingsRequestPayload(
        deviceId: String,
        watchKey: String,
        settings: WatchSettingsConfig,
        action: String
    ) -> [String: Any] {

        return [
            "deviceId": deviceId,
            "firebaseKey": watchKey,
            "settings": settings.toDictionary(),
            "action": action,
            "status": "pending",
            "requestedAt": Int64(Date().timeIntervalSince1970 * 1000),
            "requestedBy": "9342225968"
        ]
    }

    
    private func registerWatchWithBackend(
        imei: String,
        ownerPhone: String,
        deviceId: String,
        watchKey: String,
        displayName: String,
        settings: [String: Any]
    ) async throws {

        try await WatchApiClient.registerWatch(
            imei: imei,
            ownerPhone: ownerPhone,
            deviceId: deviceId,
            firebaseKey: watchKey,
            label: displayName
        )

        let data = try JSONSerialization.data(withJSONObject: settings)
        let watchSettings = try JSONDecoder().decode(
            WatchSettingsConfig.self,
            from: data
        )

        try await WatchApiClient.updateWatchSettings(
            deviceId: deviceId,
            ownerPhone: ownerPhone,
            settings: watchSettings
        )
    }
    
    private func writeWatchFirebasePaths(
        _ updates: [String: Any]
    ) async throws {
        try await withCheckedThrowingContinuation {
            (continuation: CheckedContinuation<Void, Error>) in

            Database.database().reference()
                .updateChildValues(updates) { error, _ in
                    if let error = error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: ())
                    }
                }
        }
    }

    private func setFirebaseValue(
        _ path: String,
        value: Any
    ) async throws {
        try await withCheckedThrowingContinuation {
            (continuation: CheckedContinuation<Void, Error>) in

            Database.database().reference()
                .child(path)
                .setValue(value) { error, _ in
                    if let error = error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: ())
                    }
                }
        }
    }
    
    @IBAction func needWatch(_ sender: Any) {
        
        if   let vc = storyboard?.instantiateViewController(withIdentifier: "BuyWatchViewController") as? BuyWatchViewController {
            navigationController?.pushViewController(vc, animated: true)
            
        }
    }
    
    @IBAction func inviteButtonTapped(_ sender: UIButton) {

//        if selectedContacts.isEmpty {
//            showAlert(
//                title: "No Contacts Selected",
//                message: "Please select at least one contact."
//            )
//            return
//        }
//
//        for contact in selectedContacts {
//            print("Name: \(contact.name)")
//            print("Phone: \(contact.phone)")
//        }

        withUserPhoneLoaded {

            self.requestSMSPermissionIfNeeded()

           }
        // Continue with your next screen or Firebase operation
    }
    
    
    @IBAction func Backbtn(_ sender: Any) {
        navigationController?.popViewController(animated: true)
    }
    
    func searchBar(
        _ searchBar: UISearchBar,
        textDidChange searchText: String
    ) {

        if searchText.isEmpty {
            filteredContacts = contacts
        } else {
            filteredContacts = contacts.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.phone.localizedCaseInsensitiveContains(searchText)
            }
        }

        contactCollectionView.reloadData()
    }
    
}
