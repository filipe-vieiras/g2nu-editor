import Combine
import SwiftUI

/// Substituto de `@State` baseado em `@StateObject`.
///
/// No SDK do macOS 27, `@State` virou macro e o plugin `SwiftUIMacros` só vem
/// com o Xcode completo; com apenas as Command Line Tools ele não compila.
/// Este wrapper tem a mesma semântica (armazenamento local à view, `$x` gera Binding).
@propertyWrapper
struct LocalState<Value>: DynamicProperty {
    final class Box: ObservableObject {
        @Published var value: Value
        init(_ value: Value) { self.value = value }
    }

    @StateObject private var box: Box

    init(wrappedValue: @autoclosure @escaping () -> Value) {
        _box = StateObject(wrappedValue: Box(wrappedValue()))
    }

    var wrappedValue: Value {
        get { box.value }
        nonmutating set { box.value = newValue }
    }

    var projectedValue: Binding<Value> { $box.value }
}
