//
//  UserProfile.swift
//  Lofeo
//
//  Created by Anita Barman Lalani on 01/12/26.
//


import Foundation


struct UserProfile: Codable {

    var email: String?
    var username: String?
    var userPhone: String?
    var sosPhone: String

    var registrationDate: String?
    var subscriptionType: String?
    var subscriptionStart: String?
    var subscriptionEnd: String?

    var device: String?
    var fcmToken: String?

    enum CodingKeys: String, CodingKey {
        case email
        case username
        case userPhone = "user_phone"
        case sosPhone = "sos_phone"
        case registrationDate = "registration_date"
        case subscriptionType = "subscription_type"
        case subscriptionStart = "subscription_start"
        case subscriptionEnd = "subscription_end"
        case device
        case fcmToken = "fcm_token"
    }
}

