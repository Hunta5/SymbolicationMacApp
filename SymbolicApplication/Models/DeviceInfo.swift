import Foundation

struct DeviceInfo: Identifiable, Hashable, Codable {
    var id: String { product }
    let product: String      // "iPhone15,2"
    let description: String  // "iPhone 14 Pro"

    static let commonDevices: [DeviceInfo] = [
        DeviceInfo(product: "iPhone8,1", description: "iPhone 6s"),
        DeviceInfo(product: "iPhone8,2", description: "iPhone 6s Plus"),
        DeviceInfo(product: "iPhone9,1", description: "iPhone 7"),
        DeviceInfo(product: "iPhone9,3", description: "iPhone 7"),
        DeviceInfo(product: "iPhone9,2", description: "iPhone 7 Plus"),
        DeviceInfo(product: "iPhone9,4", description: "iPhone 7 Plus"),
        DeviceInfo(product: "iPhone10,1", description: "iPhone 8"),
        DeviceInfo(product: "iPhone10,4", description: "iPhone 8"),
        DeviceInfo(product: "iPhone10,2", description: "iPhone 8 Plus"),
        DeviceInfo(product: "iPhone10,5", description: "iPhone 8 Plus"),
        DeviceInfo(product: "iPhone10,3", description: "iPhone X"),
        DeviceInfo(product: "iPhone10,6", description: "iPhone X"),
        DeviceInfo(product: "iPhone11,2", description: "iPhone XS"),
        DeviceInfo(product: "iPhone11,4", description: "iPhone XS Max"),
        DeviceInfo(product: "iPhone11,6", description: "iPhone XS Max"),
        DeviceInfo(product: "iPhone11,8", description: "iPhone XR"),
        DeviceInfo(product: "iPhone12,1", description: "iPhone 11"),
        DeviceInfo(product: "iPhone12,3", description: "iPhone 11 Pro"),
        DeviceInfo(product: "iPhone12,5", description: "iPhone 11 Pro Max"),
        DeviceInfo(product: "iPhone12,8", description: "iPhone SE (2nd gen)"),
        DeviceInfo(product: "iPhone13,1", description: "iPhone 12 mini"),
        DeviceInfo(product: "iPhone13,2", description: "iPhone 12"),
        DeviceInfo(product: "iPhone13,3", description: "iPhone 12 Pro"),
        DeviceInfo(product: "iPhone13,4", description: "iPhone 12 Pro Max"),
        DeviceInfo(product: "iPhone14,4", description: "iPhone 13 mini"),
        DeviceInfo(product: "iPhone14,5", description: "iPhone 13"),
        DeviceInfo(product: "iPhone14,2", description: "iPhone 13 Pro"),
        DeviceInfo(product: "iPhone14,3", description: "iPhone 13 Pro Max"),
        DeviceInfo(product: "iPhone14,6", description: "iPhone SE (3rd gen)"),
        DeviceInfo(product: "iPhone14,7", description: "iPhone 14"),
        DeviceInfo(product: "iPhone14,8", description: "iPhone 14 Plus"),
        DeviceInfo(product: "iPhone15,2", description: "iPhone 14 Pro"),
        DeviceInfo(product: "iPhone15,3", description: "iPhone 14 Pro Max"),
        DeviceInfo(product: "iPhone15,4", description: "iPhone 15"),
        DeviceInfo(product: "iPhone15,5", description: "iPhone 15 Plus"),
        DeviceInfo(product: "iPhone16,1", description: "iPhone 15 Pro"),
        DeviceInfo(product: "iPhone16,2", description: "iPhone 15 Pro Max"),
        DeviceInfo(product: "iPhone17,1", description: "iPhone 16 Pro"),
        DeviceInfo(product: "iPhone17,2", description: "iPhone 16 Pro Max"),
        DeviceInfo(product: "iPhone17,3", description: "iPhone 16"),
        DeviceInfo(product: "iPhone17,4", description: "iPhone 16 Plus"),
    ]
}
