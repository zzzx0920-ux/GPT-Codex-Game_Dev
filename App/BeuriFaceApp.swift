import SwiftUI
import ARKit

@main
struct BeuriFaceApp: App {
    @StateObject private var capture = FaceCapture()
    @Environment(\.scenePhase) private var scenePhase
    var body: some Scene {
        WindowGroup {
            FaceScreen(capture: capture)
                .preferredColorScheme(.dark)
                .onChange(of: scenePhase) { phase in capture.setForeground(phase == .active) }
        }
    }
}

struct CameraPreview: UIViewRepresentable {
    let session: ARSession
    func makeUIView(context: Context) -> ARSCNView {
        let view = ARSCNView(frame: .zero)
        view.session = session
        view.automaticallyUpdatesLighting = false
        view.preferredFramesPerSecond = 30
        return view
    }
    func updateUIView(_ uiView: ARSCNView, context: Context) {}
}

struct FaceScreen: View {
    @ObservedObject var capture: FaceCapture
    @State private var settings = false
    private let accent = Color(red: 0.2, green: 0.86, blue: 0.69)
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("베우리 페이스").font(.largeTitle.bold())
                        Text("베우리 표정에 맞춘 얼굴 추적").foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button { settings = true } label: { Image(systemName: "slider.horizontal.3").font(.title2) }
                        .accessibilityLabel("연결 설정")
                }
                CameraPreview(session: capture.session)
                    .frame(height: 300).clipShape(RoundedRectangle(cornerRadius: 24))
                    .overlay(alignment: .bottom) {
                        Text(capture.tracking).font(.subheadline.bold()).padding(12)
                            .frame(maxWidth: .infinity).background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 18)).padding(10)
                    }
                HStack(spacing: 12) {
                    meter("왼눈", value: capture.values[0])
                    meter("오른눈", value: capture.values[1])
                    meter("입 벌림", value: capture.values[2])
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("송신 \(capture.network.sentFPS) fps").font(.headline.monospacedDigit())
                        Spacer()
                        Text("프레임 대기 \(capture.network.frameAgeMS) ms").font(.subheadline.monospacedDigit())
                    }
                    Text(capture.network.message).font(.caption).foregroundStyle(.secondary)
                    Text("대기 시간은 아이폰 내부 측정값입니다. PC 도착 여부와 전체 지연은 PC에서 확인하세요.")
                        .font(.caption2).foregroundStyle(.secondary)
                }.padding(16).background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
                Button {
                    if capture.running { capture.stop() } else { capture.start() }
                } label: {
                    Label(capture.running ? "전송 멈추기" : "얼굴 전송 시작", systemImage: capture.running ? "stop.fill" : "play.fill")
                        .font(.headline).frame(maxWidth: .infinity).padding(18)
                }.buttonStyle(.borderedProminent).tint(accent).foregroundStyle(.black)
                Text(capture.useUSB ? "USB 케이블로 PC에 연결하고 PC의 베우리 USB 연결을 실행하세요. 인터넷이나 Wi-Fi 없이 표정 수치를 보냅니다." : "아이폰과 PC를 같은 공유기에 연결하세요. 카메라 영상은 저장하거나 전송하지 않고, 베우리에 필요한 표정 수치만 보냅니다.")
                    .font(.caption).foregroundStyle(.secondary)
            }.padding(22)
        }.background(Color(red: 0.035, green: 0.055, blue: 0.065))
        .sheet(isPresented: $settings) {
            NavigationStack {
                Form {
                    Section("연결 방식") {
                        Picker("전송 경로", selection: $capture.useUSB) {
                            Text("USB 케이블").tag(true)
                            Text("Wi-Fi").tag(false)
                        }.disabled(capture.running)
                    }
                    Section("베우리 PC") {
                        if !capture.useUSB {
                        TextField("PC IP 주소", text: $capture.host).keyboardType(.decimalPad)
                        TextField("포트", text: $capture.port).keyboardType(.numberPad)
                        }
                        TextField("Subject", text: $capture.subject).textInputAutocapitalization(.never).autocorrectionDisabled()
                    }.disabled(capture.running)
                    Section("전송") {
                        Picker("최대 전송 속도", selection: $capture.fps) {
                            Text("30 fps").tag(30); Text("60 fps").tag(60)
                        }.disabled(capture.running)
                        Text("기본 Subject iPhone은 현재 베우리 설정과 같습니다. 기존 Live Link Face의 전송은 꺼주세요.")
                    }
                    if capture.running { Text("연결 설정은 전송을 멈춘 뒤 바꿀 수 있습니다.") }
                }.navigationTitle("연결 설정").toolbar { Button("완료") { settings = false } }
            }
        }
    }
    private func meter(_ label: String, value: Float) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text("\(Int(min(1, max(0, value)) * 100))%").font(.title2.bold().monospacedDigit())
            ProgressView(value: Double(min(1, max(0, value)))).tint(accent)
        }.frame(maxWidth: .infinity).padding(12).background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
    }
}
