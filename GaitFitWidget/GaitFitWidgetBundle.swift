import SwiftUI
import WidgetKit

@main
struct GaitFitWidgetBundle: WidgetBundle {
    var body: some Widget {
        GaitFitQuickStepsWidget()
        GaitFitLiveActivity()
    }
}
