//  MovieListView.swift
//  CursoIOS
//
//  Pantalla de listado de películas consumiendo https://api.themoviedb.org/3/.

import SwiftUI

struct MovieListView: View {
    @StateObject private var viewModel: MovieListViewModel
    @EnvironmentObject private var favoritesStore: MovieFavoritesStore
    @State private var selectedMovie: MovieListItem?
    private let gridColumns: [GridItem] = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    @MainActor
    init(viewModel: MovieListViewModel? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel ?? MovieListViewModel())
    }

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()
            if viewModel.isLoadingInitial || (!viewModel.hasCompletedInitialLoad && viewModel.movies.isEmpty) {
                loadingStateView.transition(.opacity.combined(with: .scale(scale: 0.94)))
            } else if let errorMessage = viewModel.errorMessage, viewModel.movies.isEmpty {
                errorStateView(message: errorMessage).transition(.opacity.combined(with: .move(edge: .bottom)))
            } else {
                contentScrollView.transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: viewModel.isLoadingInitial)
        .navigationTitle("Películas")
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $viewModel.searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Buscar películas...")
        .refreshable { await viewModel.refresh() }
        .onAppear { Task { await viewModel.loadInitialPage() } }
        .navigationDestination(item: $selectedMovie) { movie in MovieDetailView(movie: movie) }
    }

    private var contentScrollView: some View {
        ScrollView(showsIndicators: false) {
            LazyVGrid(columns: gridColumns, spacing: 16) {
                ForEach(viewModel.displayedMovies) { movie in
                    MovieCardView(movie: movie)
                        .onTapGesture { selectedMovie = movie }
                        .onAppear {
                            if movie.id == viewModel.displayedMovies.last?.id {
                                Task { await viewModel.loadNextPage() }
                            }
                        }
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
        }
    }

    private var loadingStateView: some View {
        VStack(spacing: 12) {
            ProgressView().scaleEffect(1.2)
            Text("Cargando películas...").font(.subheadline).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

}

private struct MovieCardView: View {
    let movie: MovieListItem
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .bottomLeading) {
                if let posterURL = movie.posterURL {
                    AsyncImage(url: posterURL) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: { Color(.tertiarySystemGroupedBackground) }
                    .frame(height: 200).clipped()
                } else { Color(.tertiarySystemGroupedBackground).frame(height: 200) }
                HStack(spacing: 4) {
                    Image(systemName: "star.fill").font(.system(size: 10, weight: .bold)).foregroundStyle(.yellow)
                    Text(String(format: "%.1f", movie.voteAverage)).font(.system(size: 10, weight: .bold)).foregroundStyle(.white)
                }.padding(6).background(.black.opacity(0.7), in: Capsule()).offset(x: 8, y: -12)
            }.cornerRadius(12)
            Text(movie.displayTitle).font(.headline.weight(.semibold)).foregroundStyle(.primary).lineLimit(2)
            HStack(spacing: 4) {
                if let year = movie.releaseYear { Text(year).font(.caption.weight(.medium)).foregroundStyle(.secondary) }
                Text(movie.genresDisplay(for: movie.genreIds)).font(.caption.weight(.medium)).foregroundStyle(.secondary).lineLimit(1)
            }
            HStack { Spacer()
                Button { favoritesStore.toggleFavorite(id: movie.id) } label: {
                    Image(systemName: favoritesStore.isFavorite(id: movie.id) ? "heart.fill" : "heart")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(favoritesStore.isFavorite(id: movie.id) ? .red : .secondary)
                        .frame(width: 32, height: 32).contentShape(Circle())
                }.buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
        .shadow(color: .black.opacity(0.04), radius: 6, y: 3)
    }
}

private extension MovieListItem {
    func genresDisplay(for ids: [Int]) -> String {
        let genreMap: [Int: String] = [
            28: "Acción", 12: "Aventura", 16: "Animación", 35: "Comedia",
            80: "Crimen", 99: "Documental", 18: "Drama", 10751: "Familia",
            14: "Fantasía", 36: "Historia", 27: "Terror", 10402: "Música",
            9648: "Misterio", 10749: "Romance", 878: "Ciencia ficción",
            10770: "Película de TV", 53: "Suspenso", 10752: "Bélica", 37: "Western"
        ]
        let names = ids.compactMap { genreMap[$0] }
        return names.isEmpty ? "Sin género" : names.joined(separator: ", ")
    }
}

#Preview("Películas - Claro") {
    NavigationStack {
        MovieListView(viewModel: MovieListViewModel(preloadedMovies: MovieListItem.sampleList))
    }
    .environmentObject(MovieFavoritesStore(initialFavorites: [13501]))
    .preferredColorScheme(.light)
}

#Preview("Películas - Oscuro") {
    NavigationStack {
        MovieListView(viewModel: MovieListViewModel(preloadedMovies: MovieListItem.sampleList))
    }
    .environmentObject(MovieFavoritesStore(initialFavorites: [13501]))
    .preferredColorScheme(.dark)
}
    private func errorStateView(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 50)).foregroundStyle(.red.opacity(0.7))
            Text("Error al cargar películas").font(.headline).foregroundStyle(.primary)
            Text(message).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(.horizontal, 40)
            Button { Task { await viewModel.refresh() } } label: {
                Text("Reintentar").font(.headline.weight(.semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 24).padding(.vertical, 10).background(.blue, in: Capsule())
            }
        }.padding()
    }
}