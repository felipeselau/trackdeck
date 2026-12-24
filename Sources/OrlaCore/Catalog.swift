import Foundation

public extension SystemAction {
    var category: ActionCategory { .mac }
}

public extension SliderFunction {
    static var builtIns: [SliderFunction] { [] }
    var detents: Int { 16 }
}

public extension PadLayout {
    var sensitiveActions: [PadAction] { [] }
}
