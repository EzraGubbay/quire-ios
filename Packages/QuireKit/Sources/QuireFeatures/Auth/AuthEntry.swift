import SwiftUI

/// Auth's entry point, the only file of this module's shared surface that Auth stories replace. No route leads here:
/// pairing is shown by the root session gate.
struct AuthEntry: View {
    var body: some View {
        FeaturePlaceholder(.auth)
    }
}
