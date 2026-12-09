import UIKit

enum Wallpaper {
    /// The built-in default background, so no screenshot has to be passed in.
    static let image: UIImage? = {
        guard let path = Bundle.main.path(forResource: "Wallpaper", ofType: "jpg") else { return nil }
        return UIImage(contentsOfFile: path)
    }()
}
