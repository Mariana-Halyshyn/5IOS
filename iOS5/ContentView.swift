import SwiftUI
import Combine

// MARK: - MODEL
struct NasaPhoto: Identifiable, Codable {
    let id = UUID()
    let title: String
    let date: String
    let url: String
    let explanation: String
}

// MARK: - DATA LAYER
class NasaAPI {
    private let apiKey = "rr9JbFXYaexCBywlf7Dw3zyYDNpUOLn49KWYcwyh"
    
    func fetchPhotos(count: Int = 10, completion: @escaping ([NasaPhoto]) -> Void) {
        let urlString = "https://api.nasa.gov/planetary/apod?api_key=\(apiKey)&count=\(count)"
        guard let url = URL(string: urlString) else {
            completion([])
            return
        }
        
        URLSession.shared.dataTask(with: url) { data, _, _ in
            guard let data = data else {
                completion([])
                return
            }
            
            // Простий JSON-парсинг без try/catch
            if let jsonArray = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
                let photos = jsonArray.compactMap { dict -> NasaPhoto? in
                    guard let title = dict["title"] as? String,
                          let date = dict["date"] as? String,
                          let url = dict["url"] as? String,
                          let explanation = dict["explanation"] as? String else {
                        return nil
                    }
                    return NasaPhoto(title: title, date: date, url: url, explanation: explanation)
                }
                DispatchQueue.main.async {
                    completion(photos)
                }
            } else {
                DispatchQueue.main.async {
                    completion([])
                }
            }
        }.resume()
    }
}

// MARK: - VIEWMODEL
class NasaViewModel: ObservableObject {
    @Published var photos: [NasaPhoto] = []
    @Published var isLoading = false
    
    private let api = NasaAPI()
    
    func loadPhotos() {
        isLoading = true
        api.fetchPhotos { [weak self] photos in
            self?.photos = photos
            self?.isLoading = false
        }
    }
}

// MARK: - VIEW
struct ContentView: View {
    @StateObject private var viewModel = NasaViewModel()
    
    var body: some View {
        NavigationView {
            Group {
                if viewModel.isLoading {
                    ProgressView("Loading NASA photos...")
                } else {
                    List {
                        ForEach(viewModel.photos) { photo in
                            NavigationLink {
                                VStack {
                                    AsyncImage(url: URL(string: photo.url)) { image in
                                        image
                                            .resizable()
                                            .scaledToFit()
                                    } placeholder: {
                                        ProgressView()
                                    }
                                    .frame(maxHeight: 300)
                                    .cornerRadius(10)
                                    .padding()
                                    
                                    Text(photo.title)
                                        .font(.headline)
                                        .padding(.top)
                                    
                                    Text(photo.date)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                        .padding(.bottom, 5)
                                    
                                    ScrollView {
                                        Text(photo.explanation)
                                            .padding()
                                    }
                                }
                                .navigationTitle("Details")
                            } label: {
                                HStack(spacing: 12) {
                                    AsyncImage(url: URL(string: photo.url)) { image in
                                        image
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 60, height: 60)
                                            .cornerRadius(8)
                                    } placeholder: {
                                        Color.gray.opacity(0.3)
                                            .frame(width: 60, height: 60)
                                            .cornerRadius(8)
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(photo.title)
                                            .font(.headline)
                                        Text(photo.date)
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("NASA Gallery")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: viewModel.loadPhotos) {
                        Label("Reload", systemImage: "arrow.clockwise")
                    }
                }
            }
            .onAppear {
                viewModel.loadPhotos()
            }
        }
    }
}

#Preview {
    ContentView()
}
