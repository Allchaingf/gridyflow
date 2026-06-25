//
//  SharedComponents.swift
//  GridyFlow
//
//  The visual grid canvas (the app's signature view), an image picker bridge,
//  and a finger-signature pad. All iOS 14 compatible (Path-based drawing).
//

import SwiftUI
import UIKit

// MARK: - Grid Canvas

/// Renders the suspended-ceiling grid: room border, main runners, cross tees,
/// tile cells, sliver highlights, hanger dots and fitting modules. Scales the
/// real millimetre solution to fit the available space.
struct GridCanvasView: View {
    let ceiling: Ceiling
    var showHangers: Bool = true
    var showFittings: Bool = true
    var highlightSlivers: Bool = true
    var dropProgress: CGFloat = 1   // 0...1 animation of the grid dropping in
    var onTapCell: ((Int, Int) -> Void)? = nil

    var body: some View {
        GeometryReader { geo in
            canvas(in: geo.size)
                .frame(width: geo.size.width, height: geo.size.height)
                .mask(
                    Rectangle()
                        .frame(height: geo.size.height * dropProgress)
                        .frame(maxHeight: .infinity, alignment: .top)
                )
        }
    }

    /// Derived geometry for a given canvas size.
    private struct Geo {
        let sol: GridSolution
        let scale: CGFloat
        let ox: CGFloat
        let oy: CGFloat
        let w: CGFloat
        let h: CGFloat
    }

    private func makeGeo(_ size: CGSize) -> Geo {
        let sol = GridEngine.solve(ceiling)
        let pad: CGFloat = 14
        let availW: CGFloat = size.width - pad * 2
        let availH: CGFloat = size.height - pad * 2
        let scale: CGFloat = min(availW / CGFloat(max(sol.lengthMM, 1)),
                                 availH / CGFloat(max(sol.widthMM, 1)))
        let w: CGFloat = CGFloat(sol.lengthMM) * scale
        let h: CGFloat = CGFloat(sol.widthMM) * scale
        let ox: CGFloat = (size.width - w) / 2
        let oy: CGFloat = (size.height - h) / 2
        return Geo(sol: sol, scale: scale, ox: ox, oy: oy, w: w, h: h)
    }

    private func canvas(in size: CGSize) -> some View {
        let g = makeGeo(size)
        return ZStack {
            RoundedRectangle(cornerRadius: 10).fill(AppColor.backgroundDeep)
            tileLayer(g)
            gridLines(g.sol, scale: g.scale, ox: g.ox, oy: g.oy, w: g.w, h: g.h)
            RoundedRectangle(cornerRadius: 2)
                .stroke(AppColor.gridLine, lineWidth: 2.5)
                .frame(width: g.w, height: g.h)
                .position(x: g.ox + g.w / 2, y: g.oy + g.h / 2)
            if showFittings { fittingLayer(g) }
            if showHangers { hangerLayer(g) }
        }
    }

    private func tileLayer(_ g: Geo) -> some View {
        ForEach(cellRects(g.sol, scale: g.scale, ox: g.ox, oy: g.oy), id: \.id) { cell in
            Rectangle()
                .fill(cell.isSliver && highlightSlivers ? AppColor.statusWarn.opacity(0.55) : AppColor.tileFill)
                .frame(width: max(cell.rect.width - 1.5, 0.5), height: max(cell.rect.height - 1.5, 0.5))
                .position(x: cell.rect.midX, y: cell.rect.midY)
                .onTapGesture { onTapCell?(cell.col, cell.row) }
        }
    }

    private func fittingLayer(_ g: Geo) -> some View {
        ForEach(ceiling.fittings) { f in
            fittingView(f, g: g)
        }
    }

    @ViewBuilder
    private func fittingView(_ f: Fitting, g: Geo) -> some View {
        if let r = cellRect(for: f, sol: g.sol, scale: g.scale, ox: g.ox, oy: g.oy) {
            RoundedRectangle(cornerRadius: 3)
                .fill(f.kind.color)
                .frame(width: max(r.width - 3, 2), height: max(r.height - 3, 2))
                .overlay(
                    Image(systemName: f.kind.icon)
                        .font(.system(size: min(r.width, r.height) * 0.4))
                        .foregroundColor(Color(hex: "0E1A2D"))
                )
                .position(x: r.midX, y: r.midY)
                .shadow(color: f.kind.color.opacity(0.7), radius: 5)
        }
    }

    private func hangerLayer(_ g: Geo) -> some View {
        ForEach(Array(g.sol.hangerPoints.enumerated()), id: \.offset) { _, p in
            Circle()
                .fill(AppColor.hanger)
                .frame(width: 5, height: 5)
                .position(x: g.ox + CGFloat(p.x) * g.scale, y: g.oy + CGFloat(p.y) * g.scale)
                .shadow(color: AppColor.yellowGlow, radius: 3)
        }
    }

    private struct CellInfo: Identifiable {
        let id = UUID()
        let col: Int
        let row: Int
        let rect: CGRect
        let isSliver: Bool
    }

    private func cellRects(_ sol: GridSolution, scale: CGFloat, ox: CGFloat, oy: CGFloat) -> [CellInfo] {
        var out: [CellInfo] = []
        let xs = sol.xAxis.cellEdges
        let ys = sol.yAxis.cellEdges
        guard xs.count > 1, ys.count > 1 else { return out }
        let module = min(sol.tileW, sol.tileH)
        for ci in 0..<(xs.count - 1) {
            for ri in 0..<(ys.count - 1) {
                let x0 = ox + CGFloat(xs[ci]) * scale
                let x1 = ox + CGFloat(xs[ci + 1]) * scale
                let y0 = oy + CGFloat(ys[ri]) * scale
                let y1 = oy + CGFloat(ys[ri + 1]) * scale
                let wmm = xs[ci + 1] - xs[ci]
                let hmm = ys[ri + 1] - ys[ri]
                let sliver = (wmm < module - 1 || hmm < module - 1) && (wmm < module / 3 || hmm < module / 3)
                out.append(CellInfo(col: ci, row: ri,
                                    rect: CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0),
                                    isSliver: sliver))
            }
        }
        return out
    }

    private func cellRect(for f: Fitting, sol: GridSolution, scale: CGFloat, ox: CGFloat, oy: CGFloat) -> CGRect? {
        let xs = sol.xAxis.cellEdges
        let ys = sol.yAxis.cellEdges
        guard f.col >= 0, f.col < xs.count - 1, f.row >= 0, f.row < ys.count - 1 else { return nil }
        let x0 = ox + CGFloat(xs[f.col]) * scale
        let x1 = ox + CGFloat(xs[f.col + 1]) * scale
        let y0 = oy + CGFloat(ys[f.row]) * scale
        let y1 = oy + CGFloat(ys[f.row + 1]) * scale
        return CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
    }

    private func gridLines(_ sol: GridSolution, scale: CGFloat, ox: CGFloat, oy: CGFloat, w: CGFloat, h: CGFloat) -> some View {
        ZStack {
            // Cross tees: all interior edges
            Path { p in
                for x in sol.xAxis.cellEdges.dropFirst().dropLast() {
                    let px = ox + CGFloat(x) * scale
                    p.move(to: CGPoint(x: px, y: oy)); p.addLine(to: CGPoint(x: px, y: oy + h))
                }
                for y in sol.yAxis.cellEdges.dropFirst().dropLast() {
                    let py = oy + CGFloat(y) * scale
                    p.move(to: CGPoint(x: ox, y: py)); p.addLine(to: CGPoint(x: ox + w, y: py))
                }
            }
            .stroke(AppColor.gridLine.opacity(0.5), lineWidth: 0.8)

            // Main runners (stronger)
            Path { p in
                let along = sol.runnerDirAlongLength
                for r in sol.mainRunners {
                    if along {
                        let py = oy + CGFloat(r) * scale
                        p.move(to: CGPoint(x: ox, y: py)); p.addLine(to: CGPoint(x: ox + w, y: py))
                    } else {
                        let px = ox + CGFloat(r) * scale
                        p.move(to: CGPoint(x: px, y: oy)); p.addLine(to: CGPoint(x: px, y: oy + h))
                    }
                }
            }
            .stroke(AppColor.gridLine, lineWidth: 2)
        }
    }
}

// MARK: - Image Picker (camera + library, iOS 14)

struct ImagePicker: UIViewControllerRepresentable {
    @Binding var imageData: Data?
    var sourceType: UIImagePickerController.SourceType = .photoLibrary
    @Environment(\.presentationMode) private var presentationMode

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        if UIImagePickerController.isSourceTypeAvailable(sourceType) {
            picker.sourceType = sourceType
        } else {
            picker.sourceType = .photoLibrary
        }
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let img = info[.originalImage] as? UIImage {
                // Downscale to keep storage small.
                let resized = img.resized(maxDimension: 1024)
                parent.imageData = resized.jpegData(compressionQuality: 0.7)
            }
            parent.presentationMode.wrappedValue.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

extension UIImage {
    func resized(maxDimension: CGFloat) -> UIImage {
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension else { return self }
        let scale = maxDimension / maxSide
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in draw(in: CGRect(origin: .zero, size: newSize)) }
    }
}

/// Photo capture button + thumbnail used across the app.
struct PhotoPickerButton: View {
    @Binding var data: Data?
    var label: String = "Add Photo"
    @State private var showSheet = false
    @State private var showPicker = false
    @State private var source: UIImagePickerController.SourceType = .photoLibrary

    var body: some View {
        VStack(spacing: 10) {
            if let data = data, let ui = UIImage(data: data) {
                Image(uiImage: ui)
                    .resizable().scaledToFill()
                    .frame(height: 160)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        Button(action: { Haptics.tap(); self.data = nil }) {
                            Image(systemName: Sym.xCircle)
                                .font(.system(size: 22))
                                .foregroundColor(.white)
                                .shadow(radius: 3)
                        }
                        .padding(8),
                        alignment: .topTrailing
                    )
            } else {
                Button(action: { showSheet = true }) {
                    HStack {
                        Image(systemName: Sym.camera)
                        Text(label)
                    }
                    .font(AppFont.semibold(15))
                    .foregroundColor(AppColor.inkSecondary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 90)
                    .background(AppColor.cardSoft)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .stroke(style: StrokeStyle(lineWidth: 1.5, dash: [6])).foregroundColor(AppColor.cardBorder))
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .actionSheet(isPresented: $showSheet) {
            ActionSheet(title: Text("Add Photo"), buttons: [
                .default(Text("Take Photo")) { source = .camera; showPicker = true },
                .default(Text("Choose from Library")) { source = .photoLibrary; showPicker = true },
                .cancel()
            ])
        }
        .sheet(isPresented: $showPicker) {
            ImagePicker(imageData: $data, sourceType: source)
        }
    }
}

// MARK: - Signature pad

struct SignaturePad: View {
    @Binding var strokes: [[CGPoint]]
    @State private var current: [CGPoint] = []

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14).fill(AppColor.card)
            RoundedRectangle(cornerRadius: 14).stroke(AppColor.cardBorder, lineWidth: 1)

            Path { p in
                for stroke in strokes { addStroke(stroke, to: &p) }
                addStroke(current, to: &p)
            }
            .stroke(AppColor.ink, style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))

            if strokes.isEmpty && current.isEmpty {
                Text("Sign here")
                    .font(AppFont.body(15))
                    .foregroundColor(AppColor.inkMuted)
            }
        }
        .frame(height: 160)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { v in current.append(v.location) }
                .onEnded { _ in
                    if !current.isEmpty { strokes.append(current); current = [] }
                }
        )
    }

    private func addStroke(_ pts: [CGPoint], to path: inout Path) {
        guard let first = pts.first else { return }
        path.move(to: first)
        for pt in pts.dropFirst() { path.addLine(to: pt) }
    }
}

// MARK: - Confirmation toast

struct Toast: View {
    let message: String
    var icon: String = Sym.checkCircle
    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: icon).foregroundColor(AppColor.statusOk)
            Text(message).font(AppFont.semibold(14)).foregroundColor(AppColor.ink)
        }
        .padding(.vertical, 12).padding(.horizontal, 18)
        .background(AppColor.card)
        .clipShape(Capsule())
        .shadow(color: .black.opacity(0.3), radius: 12, y: 6)
    }
}

/// View modifier that shows a transient confirmation toast.
struct ToastModifier: ViewModifier {
    @Binding var message: String?
    func body(content: Content) -> some View {
        ZStack {
            content
            if let msg = message {
                VStack {
                    Spacer()
                    Toast(message: msg)
                        .padding(.bottom, 90)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                        withAnimation(.spring()) { message = nil }
                    }
                }
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: message)
    }
}

extension View {
    func toast(_ message: Binding<String?>) -> some View { modifier(ToastModifier(message: message)) }
}
