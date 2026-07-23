//
//  _odoWidgetBundle.swift
//  9odoWidget
//
//  Created by 김나영 on 7/21/26.
//

import WidgetKit
import SwiftUI

@main
struct _odoWidgetBundle: WidgetBundle {
    var body: some Widget {
        _odoWidget()
        _odoWidgetControl()
        _odoWidgetLiveActivity()
    }
}
