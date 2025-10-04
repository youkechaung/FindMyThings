import SwiftUI
import UIKit

struct MultiImageUploadView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var itemManager: ItemManager
    @EnvironmentObject private var supabaseService: SupabaseService
    @EnvironmentObject private var authService: AuthService
    @StateObject private var locationManager = LocationManager.shared

    @State private var selectedImages: [UIImage] = []
    // Per-image editable entries
    @State private var entries: [Entry] = []
    @State private var showingPicker = false
    @State private var selectedLocation: Location?
    @State private var isSaving = false
    @State private var showingSuccess = false
    @State private var addedCount = 0
    // Batch defaults
    @State private var defaultName: String = ""
    @State private var defaultCategoryLevel1: String = ""
    @State private var defaultCategoryLevel2: String? = nil
    @State private var defaultCategoryLevel3: String? = nil
    @State private var defaultEstimatedPrice: Double = 0
    // Category picker for editing specific entry
    @State private var editingCategoryIndex: Int? = nil

    var body: some View {
        NavigationView {
            Form {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(Array(selectedImages.enumerated()), id: \.offset) { index, img in
                                Image(uiImage: img)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 90, height: 90)
                                    .clipped()
                                    .cornerRadius(8)
                            }
                            Button(action: { showingPicker = true }) {
                                VStack(spacing: 6) {
                                    Image(systemName: "plus")
                                        .font(.title2)
                                    Text("选择图片")
                                        .font(.caption)
                                }
                                .frame(width: 90, height: 90)
                                .background(Color.gray.opacity(0.1))
                                .cornerRadius(8)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                } header: {
                    Text("选择多张图片")
                }

                // Batch defaults
                Section {
                    TextField("默认名称（可留空）", text: $defaultName)
                    HStack {
                        Text("默认价格")
                        TextField("0", value: $defaultEstimatedPrice, format: .number)
                            .keyboardType(.decimalPad)
                    }
                    HStack {
                        Text(defaultCategoryLevel1.isEmpty ? "默认类别" : defaultCategoryLevel1)
                            .foregroundColor(defaultCategoryLevel1.isEmpty ? .blue : .primary)
                        Spacer()
                        Button("选择") {
                            // Use a temporary entry to reuse picker; we set index to -1 as batch
                            editingCategoryIndex = -1
                        }.foregroundColor(.blue)
                    }
                    Button("应用到全部") {
                        applyDefaultsToAll()
                    }
                } header: {
                    Text("批量默认设置")
                }

                // Per-image overrides list
                if !entries.isEmpty {
                    Section {
                        ForEach(entries.indices, id: \.self) { idx in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(alignment: .top, spacing: 12) {
                                    Image(uiImage: entries[idx].image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 70, height: 70)
                                        .clipped()
                                        .cornerRadius(6)
                                    VStack(alignment: .leading, spacing: 8) {
                                        TextField("名称（留空则用默认）", text: $entries[idx].name)
                                        HStack {
                                            Text("价格")
                                            TextField("0", value: $entries[idx].estimatedPrice, format: .number)
                                                .keyboardType(.decimalPad)
                                        }
                                        Button(action: { editingCategoryIndex = idx }) {
                                            HStack {
                                                let label = entries[idx].categoryLevel1?.isEmpty == false ? entries[idx].categoryLevel1! : (defaultCategoryLevel1.isEmpty ? "选择类别（可留空）" : "类别：\(defaultCategoryLevel1)")
                                                Text(label)
                                                    .foregroundColor((entries[idx].categoryLevel1?.isEmpty == false) || !defaultCategoryLevel1.isEmpty ? .primary : .blue)
                                                Spacer()
                                                Image(systemName: "chevron.right").foregroundColor(.gray)
                                            }
                                        }
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    } header: {
                        Text("逐项编辑（可选）")
                    }
                }

                Section {
                    Button(action: { selectedLocation = nil; showingLocationPicker = true }) {
                        HStack {
                            Text(selectedLocation?.fullPath ?? "选择位置")
                                .foregroundColor(selectedLocation == nil ? .blue : .primary)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundColor(.gray)
                        }
                    }
                } header: {
                    Text("存放位置")
                }

                Section {
                    Button(action: save) {
                        if isSaving {
                            ProgressView()
                        } else {
                            Text("创建物品（\(selectedImages.count)）")
                        }
                    }
                    .disabled(selectedImages.isEmpty || isSaving)
                }
            }
            .navigationTitle("多图上传")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { dismiss() }
                }
            }
        }
        .sheet(isPresented: $showingPicker) {
            MultiImagePicker(images: $selectedImages)
        }
        .sheet(isPresented: $showingLocationPicker) {
            LocationPickerView(selectedLocation: $selectedLocation)
        }
        .sheet(isPresented: Binding(get: { editingCategoryIndex != nil }, set: { if !$0 { editingCategoryIndex = nil } })) {
            if let idx = editingCategoryIndex {
                if idx == -1 {
                    CategoryPickerView(
                        selectedCategoryLevel1: $defaultCategoryLevel1,
                        selectedCategoryLevel2: Binding(get: { defaultCategoryLevel2 }, set: { defaultCategoryLevel2 = $0 }),
                        selectedCategoryLevel3: Binding(get: { defaultCategoryLevel3 }, set: { defaultCategoryLevel3 = $0 }),
                        itemManager: itemManager
                    )
                    .environmentObject(supabaseService)
                } else if entries.indices.contains(idx) {
                    CategoryPickerView(
                        selectedCategoryLevel1: Binding(get: { entries[idx].categoryLevel1 ?? "" }, set: { entries[idx].categoryLevel1 = $0 }),
                        selectedCategoryLevel2: Binding(get: { entries[idx].categoryLevel2 }, set: { entries[idx].categoryLevel2 = $0 }),
                        selectedCategoryLevel3: Binding(get: { entries[idx].categoryLevel3 }, set: { entries[idx].categoryLevel3 = $0 }),
                        itemManager: itemManager
                    )
                    .environmentObject(supabaseService)
                }
            }
        }
        .alert("已创建 \(addedCount) 个物品", isPresented: $showingSuccess) {
            Button("好的") { dismiss() }
        }
        .onChange(of: selectedImages) { _ in
            syncEntriesWithSelectedImages()
        }
    }

    @State private var showingLocationPicker = false

    private func save() {
        guard let locationPath = selectedLocation?.fullPath else { return }
        isSaving = true

        Task {
            var count = 0
            var nextNumberInt = (itemManager.items.compactMap { Int($0.itemNumber) }.max() ?? 0) + 1
            for entry in entries {
                var imageURLString: String? = nil
                if let data = entry.image.jpegData(compressionQuality: 0.8) {
                    imageURLString = data.base64EncodedString()
                }

                let item = Item(
                    itemNumber: String(format: "%06d", nextNumberInt),
                    name: entry.name.isEmpty ? (defaultName.isEmpty ? "新物品" : defaultName) : entry.name,
                    location: locationPath,
                    description: "",
                    categoryLevel1: (entry.categoryLevel1?.isEmpty == false ? entry.categoryLevel1! : defaultCategoryLevel1),
                    categoryLevel2: entry.categoryLevel2 ?? defaultCategoryLevel2,
                    categoryLevel3: entry.categoryLevel3 ?? defaultCategoryLevel3,
                    estimatedPrice: entry.estimatedPrice ?? defaultEstimatedPrice,
                    imageURL: imageURLString,
                    userID: authService.currentUser?.id,
                    userName: nil,
                    phoneNumber: nil
                )

                do {
                    try await itemManager.addItem(item)
                    count += 1
                    nextNumberInt += 1
                } catch {
                    // ignore single failure, continue others
                }
            }

            await MainActor.run {
                self.addedCount = count
                self.isSaving = false
                self.showingSuccess = true
            }
        }
    }

    private func applyDefaultsToAll() {
        for idx in entries.indices {
            if entries[idx].name.isEmpty && !defaultName.isEmpty {
                entries[idx].name = defaultName
            }
            if (entries[idx].estimatedPrice == nil) && defaultEstimatedPrice != 0 {
                entries[idx].estimatedPrice = defaultEstimatedPrice
            }
            if entries[idx].categoryLevel1 == nil && !defaultCategoryLevel1.isEmpty {
                entries[idx].categoryLevel1 = defaultCategoryLevel1
                entries[idx].categoryLevel2 = defaultCategoryLevel2
                entries[idx].categoryLevel3 = defaultCategoryLevel3
            }
        }
    }

    private func syncEntriesWithSelectedImages() {
        // Keep existing entries for still-present images; add new entries for new images
        var newEntries: [Entry] = []
        for image in selectedImages {
            if let existing = entries.first(where: { $0.image.isEqualTo(image) }) {
                newEntries.append(existing)
            } else {
                var entry = Entry(image: image)
                // Pre-fill with defaults if present
                if !defaultName.isEmpty { entry.name = defaultName }
                if defaultEstimatedPrice != 0 { entry.estimatedPrice = defaultEstimatedPrice }
                if !defaultCategoryLevel1.isEmpty {
                    entry.categoryLevel1 = defaultCategoryLevel1
                    entry.categoryLevel2 = defaultCategoryLevel2
                    entry.categoryLevel3 = defaultCategoryLevel3
                }
                newEntries.append(entry)
            }
        }
        entries = newEntries
    }

    // Entry model for per-image edits
    struct Entry: Identifiable, Equatable {
        let id = UUID()
        var image: UIImage
        var name: String = ""
        var estimatedPrice: Double? = nil
        var categoryLevel1: String? = nil
        var categoryLevel2: String? = nil
        var categoryLevel3: String? = nil

        static func == (lhs: Entry, rhs: Entry) -> Bool {
            return lhs.id == rhs.id
        }
    }

    // UIImage equality helper by data comparison
}

private extension UIImage {
    func isEqualTo(_ other: UIImage) -> Bool {
        if let d1 = self.pngData(), let d2 = other.pngData() {
            return d1 == d2
        }
        return false
    }
}


