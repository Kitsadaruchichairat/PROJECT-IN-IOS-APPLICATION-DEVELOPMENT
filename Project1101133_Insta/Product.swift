import Foundation
import UIKit
struct ShopProduct: Identifiable, Codable {
    var id: String
    var name: String
    var price: String
    var imageURL: String?   // ใช้เก็บ URL จาก Firebase Storage
    var link: String?
}


