//  MovieListViewModel.swift
//  CursoIOS
//
//  ViewModel de la pantalla de listado de películas (arquitectura MVVM).
//  Coordina la carga de películas desde TMDB y la gestión de favoritos/búsqueda.

import Combine
import Foundation

enum MovieFilterOption: String, CaseIterable, Identifiable {
    case all = "Todos"
    case favorites = "Favoritos"
    var id: String { rawValue }
}

@MainActor
final class MovieListViewModel: ObservableObject {

    @Published private(set) var movies: [MovieListItem] = []
    @Published var searchText: String = ""
    @Published var selectedFilter: MovieFilterOption = .all
    @Published private(set) var isLoadingInitial: Bool = false
    @Published private(set) var isLoadingMore: Bool = false
    @Published private(set) var hasCompletedInitialLoad: Bool = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var totalCount: Int = 0
    @Published private(set) var hasMorePages: Bool = true

    private var currentPage: Int = 1
    private let pageSize: Int = 20
    private var activeLoadRequestID: UUID?
    private var loadTask: Task<Void, Never>?

    private let service: MovieServiceProtocol
    private let favoritesStore: MovieFavoritesStore

    init(
        service: MovieServiceProtocol? = nil,
        favoritesStore: MovieFavoritesStore? = nil
    ) {
        self.service = service ?? MovieService.shared
        self.favoritesStore = favoritesStore ?? MovieFavoritesStore()
    }

    func loadInitialPage() async {
        guard !hasCompletedInitialLoad || movies.isEmpty else { return }
        let requestID = UUID()
        activeLoadRequestID = requestID
        isLoadingInitial = true
        errorMessage = nil
        currentPage = 1
        loadTask = Task { [weak self] in
            guard let self else { return }
            await self.fetchPage(page: 1, requestID: requestID, isInitial: true)
        }
    }

    func loadNextPage() async {
        guard !isLoadingMore, hasMorePages, !isLoadingInitial else { return }
        let nextPage = currentPage + 1
        let requestID = UUID()
        activeLoadRequestID = requestID
        isLoadingMore = true
        loadTask = Task { [weak self] in
            guard let self else { return }
            await self.fetchPage(page: nextPage, requestID: requestID, isInitial: false)
        }
    }

    func refresh() async {
        movies.removeAll()
        currentPage = 1
        hasMorePages = true
        hasCompletedInitialLoad = false
        errorMessage = nil
        await loadInitialPage()
    }

    var displayedMovies: [MovieListItem] {
        var filtered = movies
        if selectedFilter == .favorites {
            filtered = filtered.filter { favoritesStore.isFavorite(id: $0.id) }
        }
        if !searchText.isEmpty {
            filtered = filtered.filter { $0.displayTitle.localizedCaseInsensitiveContains(searchText) }
        }
        return filtered
    }

    private func fetchPage(page: Int, requestID: UUID, isInitial: Bool) async {
        defer {
            if activeLoadRequestID == requestID {
                if isInitial { isLoadingInitial = false } else { isLoadingMore = false }
                loadTask = nil
            }
        }
        do {
            let response = try await service.fetchDiscoverMovies(page: page)
            guard activeLoadRequestID == requestID else { return }
            let newMovies = response.results
            if isInitial { movies = newMovies } else { movies.append(contentsOf: newMovies) }
            currentPage = response.page
            totalCount = response.totalResults
            hasMorePages = response.page < response.totalPages
            hasCompletedInitialLoad = true
            errorMessage = nil
        } catch is CancellationError {
            guard activeLoadRequestID == requestID, !Task.isCancelled else { return }
            if movies.isEmpty { errorMessage = "La conexión fue interrumpida. Intenta nuevamente." }
        } catch {
            guard activeLoadRequestID == requestID else { return }
            if (error as NSError).code == NSURLErrorCancelled && Task.isCancelled { return }
            if movies.isEmpty { errorMessage = error.localizedDescription } else { errorMessage = nil }
            hasCompletedInitialLoad = true
        }
    }
}

// MARK: - Previews

extension MovieListViewModel {
    convenience init(preloadedMovies: [MovieListItem]) {
        self.init(service: PreviewMovieService(), favoritesStore: MovieFavoritesStore())
        self.movies = preloadedMovies
        self.hasCompletedInitialLoad = true
    }
}

private final class PreviewMovieService: MovieServiceProtocol {
    func fetchDiscoverMovies(page: Int) async throws -> MovieListResponse {
        MovieListResponse(
            page: 1, totalPages: 1,
            totalResults: MovieListItem.sampleList.count,
            results: MovieListItem.sampleList
        )
    }
    func fetchMovieDetail(id: Int) async throws -> MovieDetail {
        MovieDetail.sampleCoraline
    }
}