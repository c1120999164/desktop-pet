import SwiftUI

struct PianistView: View {
    @ObservedObject var model: PetModel

    var body: some View {
        GeometryReader { geo in
            Canvas { context, size in
                BandRenderer.draw(context: context, size: size, model: model)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .background(Color.clear)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0).onEnded { value in
                    if hypot(value.translation.width, value.translation.height) < 4,
                       let role = model.role(at: value.location) {
                        model.startSolo(role)
                    }
                }
            )
            .contextMenu {
                if model.canCallBand {
                    Button("兄弟们一起来！") {
                        model.callBandTogether()
                    }
                }
                Button("solo一段") {
                    model.startSolo(model.hoveredRole)
                }
                Divider()
                Button("退出小宠物") {
                    NSApp.terminate(nil)
                }
            }
            .onAppear {
                model.setStage(geo.size)
            }
            .onChange(of: geo.size) { _ in
                model.setStage(geo.size)
            }
        }
    }
}
