import QtQuick
import QtQuick.Controls

// Design-system boundary around StackView. Features use this instead of
// importing QtQuick.Controls directly; StackView's own transition behavior is
// preserved. The enum mirrors StackView.Operation so ported code never has to
// touch the Controls type.
StackView {
    id: root

    // These mirror StackView.Operation exactly:
    // Transition(-1), Immediate(0), PushTransition(1), ReplaceTransition(2),
    // PopTransition(3). Do not infer them from list order.
    enum Mode {
        Transition = -1,
        Immediate = 0,
        PushTransition = 1,
        ReplaceTransition = 2,
        PopTransition = 3
    }
}
