import AVFoundation
import DoseWiseCore
import PhotosUI
import SwiftUI
import VisionKit

struct ScanFlowView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.openURL) private var openURL
  @State private var model = ScanViewModel()
  @State private var isScanning = false
  @State private var photo: PhotosPickerItem?
  @State private var isPickingPhoto = false
  @State private var isEnteringByHand = false

  var body: some View {
    content
      .navigationTitle("Scan a label")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel") {
            model.cancel()
            dismiss()
          }
        }
      }
      .task { model.prepare() }
      .onChange(of: model.phase) { _, phase in
        if case .review(let result, _) = phase {
          AccessibilityNotification.Announcement(
            result.concerns.isEmpty
              ? String(localized: "Label read. Check each detail before you confirm.")
              : String(localized: "Label read. Some fields need checking.")
          ).post()
        }
      }
      .onDisappear { model.cancel() }
      .fullScreenCover(isPresented: $isScanning) {
        DocumentScannerView { image in
          isScanning = false
          if let image { model.process(image) }
        }
        .ignoresSafeArea()
      }
      .photosPicker(isPresented: $isPickingPhoto, selection: $photo, matching: .images)
      .onChange(of: photo) { _, item in
        guard let item else { return }
        photo = nil
        Task { await load(item) }
      }
      .sheet(isPresented: $isEnteringByHand) {
        NavigationStack { MedicationEditorView(mode: .add(sourceText: nil)) }
      }
  }

  @ViewBuilder
  private var content: some View {
    switch model.phase {
    case .choosing:
      chooser
    case .recognising:
      ProgressView("Reading your label on this iPhone…")
        .controlSize(.large)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    case .extracting(let partial):
      ExtractingView(partial: partial)
    case .review(let result, let lines):
      ReviewView(result: result, lines: lines, createdByAI: true, notice: nil) { dismiss() }
    case .manual(let lines, let reason):
      ReviewView(
        result: ExtractionResult.grounded(MedicationDraft(), against: lines),
        lines: lines,
        createdByAI: false,
        notice: reason
      ) { dismiss() }
    case .problem(let problem, let lines):
      problemView(problem, lines: lines)
    }
  }

  private var chooser: some View {
    List {
      Section {
        if VNDocumentCameraViewController.isSupported && cameraAllowed {
          Button("Scan with the camera", systemImage: "doc.viewfinder") { isScanning = true }
            .font(.title3)
            .frame(minHeight: 56)
        } else if VNDocumentCameraViewController.isSupported {
          Text("DoseWise needs the camera to scan labels. You can allow it in Settings.")
          Button("Open Settings", systemImage: "gear") { openSettings() }
            .frame(minHeight: 44)
        }
        Button("Choose a photo", systemImage: "photo") { isPickingPhoto = true }
          .frame(minHeight: 44)
      } footer: {
        Text("Lay the label flat, use good light, and fill the frame with the label.")
      }
      Section {
        Label(
          model.aiStatus.message,
          systemImage: model.aiStatus == .available ? "checkmark.shield" : "info.circle")
        if model.aiStatus == .appleIntelligenceOff {
          Button("Open Settings", systemImage: "gear") { openSettings() }
            .frame(minHeight: 44)
        }
        Button("Enter by hand instead", systemImage: "keyboard") { isEnteringByHand = true }
          .frame(minHeight: 44)
      }
    }
  }

  private func problemView(_ problem: ScanProblem, lines: [OCRLine]) -> some View {
    List {
      Section {
        Label(problem.message, systemImage: "exclamationmark.triangle")
      }
      Section {
        if problem.canRetake {
          Button("Try another photo", systemImage: "camera") { model.restart() }
            .frame(minHeight: 44)
        }
        if problem.canRetry {
          Button("Try again", systemImage: "arrow.clockwise") { model.retryExtraction(lines) }
            .frame(minHeight: 44)
        }
        Button("Enter by hand", systemImage: "keyboard") {
          if lines.isEmpty {
            isEnteringByHand = true
          } else {
            model.enterManually(lines, reason: problem.message)
          }
        }
        .frame(minHeight: 44)
      }
    }
  }

  private var cameraAllowed: Bool {
    let status = AVCaptureDevice.authorizationStatus(for: .video)
    return status != .denied && status != .restricted
  }

  private func openSettings() {
    if let url = URL(string: UIApplication.openSettingsURLString) {
      openURL(url)
    }
  }

  private func load(_ item: PhotosPickerItem) async {
    guard let data = try? await item.loadTransferable(type: Data.self),
      let image = UIImage(data: data)
    else { return }
    model.process(image)
  }
}

struct ExtractingView: View {
  let partial: MedicationDraft

  var body: some View {
    List {
      Section {
        ProgressView("Filling in the details on this iPhone…")
          .frame(maxWidth: .infinity)
          .padding(.vertical)
      }
      Section("So far") {
        if !partial.drugName.isEmpty {
          LabeledContent("Drug name", value: partial.drugName)
        }
        if let strength = partial.strength {
          LabeledContent("Strength", value: strength)
        }
        if let dose = partial.doseAmount {
          LabeledContent("Dose", value: dose)
        }
        if partial.frequency != .notStated {
          LabeledContent("How often", value: partial.frequency.label)
        }
      }
    }
  }
}
