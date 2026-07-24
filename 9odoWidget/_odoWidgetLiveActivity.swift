//
//  _odoWidgetLiveActivity.swift
//  9odoWidget
//
//  Created by 김나영 on 7/21/26.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct _odoWidgetAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Dynamic stateful properties about your activity go here!
        var emoji: String
    }

    // Fixed non-changing properties about your activity go here!
    var name: String
}

struct _odoWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: _odoWidgetAttributes.self) { context in
            // Lock screen/banner UI goes here
            VStack {
                Text("Hello \(context.state.emoji)")
            }
            .activityBackgroundTint(Color.cyan)
            .activitySystemActionForegroundColor(Color.black)

        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI goes here.  Compose the expanded UI through
                // various regions, like leading/trailing/center/bottom
                DynamicIslandExpandedRegion(.leading) {
                    Text("Leading")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("Trailing")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Bottom \(context.state.emoji)")
                    // more content
                }
            } compactLeading: {
                Text("L")
            } compactTrailing: {
                Text("T \(context.state.emoji)")
            } minimal: {
                Text(context.state.emoji)
            }
            .widgetURL(URL(string: "http://www.apple.com"))
            .keylineTint(Color.red)
        }
    }
}

extension _odoWidgetAttributes {
    fileprivate static var preview: _odoWidgetAttributes {
        _odoWidgetAttributes(name: "World")
    }
}

extension _odoWidgetAttributes.ContentState {
    fileprivate static var smiley: _odoWidgetAttributes.ContentState {
        _odoWidgetAttributes.ContentState(emoji: "😀")
     }
     
     fileprivate static var starEyes: _odoWidgetAttributes.ContentState {
         _odoWidgetAttributes.ContentState(emoji: "🤩")
     }
}

#Preview("Notification", as: .content, using: _odoWidgetAttributes.preview) {
   _odoWidgetLiveActivity()
} contentStates: {
    _odoWidgetAttributes.ContentState.smiley
    _odoWidgetAttributes.ContentState.starEyes
}
