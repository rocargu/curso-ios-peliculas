//  MovieDetailViewModel.swift
//  CursoIOS
//
//  ViewModel de la pantalla de detalle de una película con soporte para TMDB API.
//
//  Sigue el mismo patrón que `PokemonDetailViewModel` pero simplificado para TMDB.

import Combine
import Foundation

/// Controlador observable del estado de `MovieDetailView`.
@MainActor
final class MovieDetailViewModel: ObservableObject {

    // MARK: - Estado Publicado

    /// Información básica recibida desde el listado (disponible de inmediato al navegar).
    let listItem: MovieListItem

    /// Detalle completo obtenido desde `GET /3/movie/{id}`.
    @Published private(set) var detail: MovieDetail?

    /// Indica si se está cargando el detalle sin datos locales previos.
    @Published private(set) var isLoading: Bool = false

    /// Indica si ya concluyó al menos un intento de carga del detalle.
    @Published private(set) var hasCompletedInitialLoad: Bool = false

    /// Mensaje de error cuando la película no está en caché local y falla la red.
    @Published private(set) var errorMessage: String?

    // MARK: - Dependencias

    private let service: MovieServiceProtocol
    private var loadTask: Task<Void, Never>?
    private var activeRequestID: UUID?

    // MARK: - Inicialización

    /// Inicializa el ViewModel con el ítem del listado y permite inyectar datos precargados para `#Preview`.
    init(
        listItem: MovieListItem,
        service: MovieServiceProtocol? = nil,
        preloadedDetail: MovieDetail? = nil,
        isPreviewMode: Bool = false
    ) {
        self.listItem = listItem
        self.service = service ?? MovieService.shared
        self.detail = preloadedDetail
        self.isLoading = (preloadedDetail == nil) && !isPreviewMode
        self.hasCompletedInitialLoad = (preloadedDetail != nil) || isPreviewMode
    }

    // MARK: - Acciones Públicas

    /// Carga el detalle de la película desde TMDB.
    func loadDetail() async {
        guard detail == nil else { return }

        let requestID = UUID()
        activeRequestID = requestID
        isLoading = true
        errorMessage = nil

        let task = Task { [weak self] in
            guard let self else { return }
            await self.fetchDetail(requestID: requestID)
        }
        loadTask = task
    }

    // MARK: - Privado

    private func fetchDetail(requestID: UUID) async {
        defer {
            if activeRequestID == requestID {
                isLoading = false
                loadTask = nil
            }
        }

        do {
            let fetchedDetail = try await service.fetchMovieDetail(id: listItem.id)
            guard activeRequestID == requestID else { return }

            self.detail = fetchedDetail
            self.errorMessage = nil
            self.hasCompletedInitialLoad = true
        } catch is CancellationError {
            guard activeRequestID == requestID, !Task.isCancelled else { return }
            if self.detail == nil {
                self.errorMessage = "La conexión fue interrumpida. Intenta nuevamente."
            }
        } catch {
            guard activeRequestID == requestID else { return }
            if (error as NSError).code == NSURLErrorCancelled && Task.isCancelled {
                return
            }
            self.errorMessage = error.localizedDescription
            self.hasCompletedInitialLoad = true
        }
    }
}

// MARK: - Previews

extension MovieDetailViewModel {
    /// ViewModel precargado con datos de ejemplo para `#Preview`.
    convenience init(
        listItem: MovieListItem,
        preloadedDetail: MovieDetail
    ) {
        self.init(listItem: listItem, service: PreviewMovieDetailService(), preloadedDetail: preloadedDetail, isPreviewMode: true)
    }
}

/// Servicio simulado para previews del detalle.
private final class PreviewMovieDetailService: MovieServiceProtocol {
    func fetchDiscoverMovies(page: Int) async throws -> MovieListResponse {
        MovieListResponse(page: 1, totalPages: 1, totalResults: 0, results: [])
    }
    func fetchMovieDetail(id: Int) async throws -> MovieDetail {
        MovieDetail.sampleCoraline
    }
}