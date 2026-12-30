import SwiftUI

/// Places can be looked at before they open; choosing one needs the days.
struct RoomThemePicker: View {
    let days: Int
    let unlocked: Bool
    let shown: PochiRoomTheme
    let onPick: (PochiRoomTheme) -> Void
    var body: some View {
        VStack(spacing:12) {
            ForEach(PochiRoomTheme.allCases) { theme in
                HStack {
                    thumbnail(theme).frame(width:44,height:44).clipShape(RoundedRectangle(cornerRadius:8))
                        .accessibilityHidden(true)
                    VStack(alignment:.leading,spacing:4) {
                        Text(localizedText(theme.title))
                        if !theme.isOpen(days:days,unlocked:unlocked) {
                            Text(localizedFormat("あと%lld日",theme.requiredDays-days)).font(pochiPixelFont(13))
                                .foregroundStyle(Color.grassDark)
                        }
                    }
                    Spacer()
                    if shown != theme {
                        Button(localizedText(theme.isOpen(days:days,unlocked:unlocked) ? "選ぶ" : "見てみる")) { onPick(theme) }
                            .padding(.horizontal,10).frame(minWidth:64,minHeight:44).foregroundStyle(Color.cream)
                            .background(Color.grassDark,in:RoundedRectangle(cornerRadius:8))
                    } else if theme.isOpen(days:days,unlocked:unlocked) {
                        Text(localizedText("選択中")).foregroundStyle(Color.grassDark).frame(minHeight:44)
                    }
                }.font(pochiPixelFont(15))
            }
        }.padding([.horizontal,.top]).foregroundStyle(Color.cocoa)
    }
    @ViewBuilder private func thumbnail(_ theme: PochiRoomTheme) -> some View {
        if let image = theme.scenery?.image(.day)?.cropping(to:CGRect(x:22,y:2,width:38,height:38)) {
            Image(decorative:image,scale:1).interpolation(.none).resizable()
        } else {
            VStack(spacing:0) {
                Color(red:0.88,green:0.86,blue:0.77)
                Color(red:0.70,green:0.77,blue:0.64)
            }
        }
    }
}
