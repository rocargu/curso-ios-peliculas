//  MovieListViewModel.swift
//  CursoIOS
//
//  ViewModel de la pantalla de listado de películas (arquitectura MVVM).
//  Coordina la carga de películas desde TMDB y la gestión de favoritos/búsqueda.
//
//  Sigue el mismo patrón que `PokemonListViewModel` pero sin persistencia en Core Data,
//  usando `UserDefaults` para favoritos y `URLSession` para la red.

import Combine
import Foundation

/// Filtros rápidos disponibles en la barra superior del listado de películas.
enum MovieFilterOption: String, CaseIterable, Identifiable {
    case all = "Todos"
    case favorites = "Favoritos"

    var id: String { rawValue }
}

/// Controlador observable que alimenta a `MovieListView`.
/// Usa `@MainActor` para asegurar que toda mutación de `@Published` ocurra en el hilo principal.
@MainActor
final class MovieListViewModel: ObservableObject {

    // MARK: - Estado Publicado para SwiftUI

    /// Lista completa de películas disponibles (descargadas de TMDB).
    @Published private(set) var movies: [MovieListItem] = []

    /// Texto ingresado por el usuario en la barra `.searchable`.
    @Published var searchText: String = ""

    /// Filtro activo (`Todos` o `Favoritos`).
    @Published var selectedFilter: MovieFilterOption = .all

    /// Indica si se está realizando la primera carga sin datos previos.
    @Published private(set) var isLoadingInitial: Bool = false

    /// Indica si se está descargando una página adicional al hacer scroll (paginación infinita).
    @Published private(set) var isLoadingMore: Bool = false

    /// Indica si ya finalizó al menos un intento de carga inicial (local o remoto).
    @Published private(set) var hasCompletedInitialLoad: Bool = false

    /// Mensaje de error amigable cuando falla la petición a TMDB.
    @Published private(set) var errorMessage: String?

    /// Total reportado por TMDB para saber cuántas películas existen en total.
    @Published private(set) var totalCount: Int = 0

    /// Indica si aún quedan más páginas por descargar en TMDB.
    @Published private(set) var hasMorePages: Bool = true

    /// Página actual de paginación.
    private var currentPage: Int = 1

    /// Tamaño de página (películas por solicitud).
    private let pageSize: Int = 20

    /// ID de la solicitud activa para cancelar peticiones obsoletas.
    private var activeLoadRequestID: UUID?

    /// Tarea de carga en curso para poder cancelarla si es necesario.
    private var loadTask: Task<Void, Never>?

    // MARK: - Dependencias

    private let service: MovieServiceProtocol
    private let favoritesStore: MovieFavoritesStore

    // MARK: - Inicialización

    /// Inicializa el ViewModel con el servicio y el almacén de favoritos inyectados.
    init(
        service: MovieServiceProtocol? = nil,
        favoritesStore: MovieFavoritesStore? = nil
    ) {
        self.service = service ?? MovieService.shared
        self.favoritesStore = favoritesStore ?? MovieFavoritesStore()
    }

    // MARK: - Acciones Públicas

    /// Carga la primera página de películas desde TMDB.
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

    /// Carga la siguiente página para paginación infinita.
    func loadNextPage() async {
        guard !isLoadingMore, hasMorePages, !isLoadingInitial else { return }

        let nextPage = currentPage + 1
        let requestID = UUID()
        activeLoadRequestID = requestID

// MARK: - Privado

    private func fetchPage(page: Int, requestID: UUID, isInitial: Bool) async {
        defer {
            if activeLoadRequestID == requestID {
                if isInitial {
                    isLoadingInitial = false
                } else {
                    isLoadingMore = false
                }
                loadTask = nil
            }
        }

        do {
            let response = try await service.fetchDiscoverMovies(page: page)
            guard activeLoadRequestID == requestID else { return }

            let newMovies = response.results
            if isInitial {
                movies = newMovies
            } else {
                movies.append(contentsOf: newMovies)
            }

            currentPage = response.page
            totalCount = response.totalResults
            hasMorePages = response.page < response.totalPages
            hasCompletedInitialLoad = true
            errorMessage = nil
        } catch is CancellationError {
            guard activeLoadRequestID == requestID, !Task.isCancelled else { return }
            if movies.isEmpty {
                errorMessage = "La conexión fue interrumpida. Intenta nuevamente."
            }
        } catch {
            guard activeLoadRequestID == requestID else { return }
            if (error as NSError).code == NSURLErrorCancelled && Task.isCancelled {
                return
            }
            if movies.isEmpty {
                errorMessage = error.localizedDescription
            } else {
                errorMessage = nil
            }
            hasCompletedInitialLoad = true
        }
    }
}

// MARK: - Previews

extension MovieListViewModel {
    /// ViewModel precargado con datos de ejemplo para `#Preview`.
    convenience init(preloadedMovies: [MovieListItem]) {
        self.init(service: PreviewMovieService(), favoritesStore: MovieFavoritesStore())
        self.movies = preloadedMovies
        self.hasCompletedInitialLoad = true
    }
}

/// Servicio simulado para previews.
private final class PreviewMovieService: MovieServiceProtocol {
    func fetchDiscoverMovies(page: Int) async throws -> MovieListResponse {
        MovieListResponse(
            page: 1,
            totalPages: 1,
            totalResults: MovieListItem.sampleList.count,
            results: MovieListItem.sampleList
        )
    }
    func fetchMovieDetail(id: Int) async throws -> MovieDetail {
        MovieDetail.sampleCoraline
    }
}
        isLoadingMore = true

        loadTask = Task { [weak self] in
            guard let self else { return }
            await self.fetchPage(page: nextPage, requestID: requestID, isInitial: false)
        }
    }

    /// Refresca el listado desde cero.
    func refresh() async {
        movies.removeAll()
        currentPage = 1
        hasMorePages = true
        hasCompletedInitialLoad = false
        errorMessage = nil
        await loadInitialPage()
    }

    /// Lista ya filtrada según pestaña activa y texto de búsqueda.
    var displayedMovies: [MovieListItem] {
        var filtered = movies

        // Aplicar filtro de favoritos
        if selectedFilter == .favorites {
            filtered = filtered.filter { favoritesStore.isFavorite(id: $0.id) }
        }

        // Aplicar búsqueda por título
        if !searchText.isEmpty {
            filtered = filtered.filter { $0.displayTitle.localizedCaseInsensitiveContains(searchText) }
        }

        return filtered
    }
}