import SwiftUI

struct GalleryFilterMenu: View {
    @Binding var filters: GalleryFilters
    let categories: [NaiVaultCategory]

    var body: some View {
        Menu {
            Section("Sort") {
                Picker("Sort", selection: $filters.sort) {
                    ForEach(GalleryFilters.Sort.allCases, id: \.self) { sort in
                        Text(sort.title).tag(sort)
                    }
                }
            }

            Section("Created") {
                Picker("Created", selection: $filters.createdWithin) {
                    ForEach(GalleryFilters.CreatedWithin.allCases, id: \.self) { range in
                        Text(range.title).tag(range)
                    }
                }
            }

            Section("Categories") {
                Picker("Category Filter", selection: $filters.categoryMode) {
                    ForEach(GalleryFilters.CategoryMode.allCases, id: \.self) { mode in
                        Text(mode.title).tag(mode)
                    }
                }

                if !categories.isEmpty {
                    Divider()

                    Menu("Select Categories") {
                        ForEach(categories, id: \.id) { category in
                            Toggle(category.title, isOn: $filters.selectedCategoryIDs.contains(category.id))
                        }

                        Divider()

                        Button("Clear Selected Categories") {
                            filters.selectedCategoryIDs = []
                        }
                        .disabled(filters.selectedCategoryIDs.isEmpty)
                    }
                }
            }

            Divider()

            Button("Reset Filters") {
                filters.reset()
            }
            .disabled(!filters.isActive)
        } label: {
            Label("Filters", systemImage: "line.3.horizontal.decrease.circle")
        }
        .help("Filter and sort images")
    }
}
