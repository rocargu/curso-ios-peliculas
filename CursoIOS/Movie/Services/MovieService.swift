//  MovieService.swift
//  CursoIOS
//
//  Capa de red (Networking) responsable de consumir la API de The Movie Database (TMDB):
//  https://developer.themoviedb.org/docs
//  Utiliza `URLSession` con Swift Concurrency (`async`/`await`) y un caché ligero en memoria
//  para evitar descargas repetidas al volver a abrir el detalle de una película.
//
//  ⚠️ IMPORTANTE: Necesitas una API Key de TMDB para que funcione.
//  1. Regístrate en https://www.themoviedb.org/
//  2. Genera un API Key (v3 auth) desde Configuración > API
//  3. Sustituye "TU_API_KEY_AQUI" por tu clave real en `apiKey`.

import Foundation

/// Errores tipados del servicio de TMDB con mensajes claros para mostrar en la interfaz.
enum MovieServiceError: LocalizedError {
    /// No se pudo construir una URL válida para el endpoint solicitado.
    case invalidURL
    /// El servidor devolvió una respuesta HTTP no válida o fuera del rango 200...299.
    case invalidResponse(statusCode: Int)
    /// La película consultada no existe (HTTP 404).
    case notFound
    /// Falló la decodificación del JSON a nuestros modelos `Decodable`.
    case decodingError
    /// Error de conectividad (sin internet, tiempo agotado, etc.).
    case networkError(Error)
    /// API Key faltante o inválida.
    case missingAPIKey

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "La dirección del servicio no es válida."
        case .invalidResponse(let statusCode):
            return "El servidor respondió con un error inesperado (código \(statusCode))."
        case .notFound:
            return "No se encontró la película solicitada."
        case .decodingError:
            return "No pudimos interpretar los datos recibidos de TMDB."
        case .networkError:
            return "No hay conexión a internet o el servidor tardó demasiado en responder."
        case .missingAPIKey:

// MARK: - Implementación Real

/// Implementación real que se conecta a `https://api.themoviedb.org/3/`.
final class MovieService: MovieServiceProtocol {

    /// Instancia compartida (singleton ligero) para reutilizar el caché entre pantallas.
    static let shared = MovieService()

    /// ⚠️ Sustituye con tu API Key real de TMDB (v3).
    /// Obtén una gratuita en https://www.themoviedb.org/settings/api
    private let apiKey: String = "eyJhbGciOiJIUzI1NiJ9.eyJhdWQiOiI0NjMyMGQ5MGI2NjFiYWE2YmE4ODdlNDA0YzZkNmU0MyIsIm5iZiI6MTU0OTMxNzU5MS4yNjgsInN1YiI6IjVjNThiNWQ3YzNhMzY4MzAyODg4NWZhMyIsInNjb3BlcyI6WyJhcGlfcmVhZCJdLCJ2ZXJzaW9uIjoxfQ.nWO-WkgQl76ftAZJlrlNN2mFxkxbWBGhTa8GTBehw30"

    /// URL base oficial de TMDB API v3.
    private let baseURL = "https://api.themoviedb.org/3"

    /// Sesión HTTP utilizada para realizar las peticiones de red.
    private let session: URLSession

    /// Decodificador JSON reutilizable.
    private let decoder = JSONDecoder()

    /// Caché en memoria para respuestas de detalle (clave: ID de la película).
    private var detailCache: [Int: MovieDetail] = [:]

    /// Inicializador con `URLSession` inyectable (por defecto usa `.shared`).
    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - Endpoints Públicos

    /// Consulta películas descubiertas: `GET /3/discover/movie?api_key=...&page=...`.
    /// - Parameter page: Número de página (empezando en 1).
    func fetchDiscoverMovies(page: Int = 1) async throws -> MovieListResponse {
        guard !apiKey.isEmpty, apiKey != "eyJhbGciOiJIUzI1NiJ9.eyJhdWQiOiI0NjMyMGQ5MGI2NjFiYWE2YmE4ODdlNDA0YzZkNmU0MyIsIm5iZiI6MTU0OTMxNzU5MS4yNjgsInN1YiI6IjVjNThiNWQ3YzNhMzY4MzAyODg4NWZhMyIsInNjb3BlcyI6WyJhcGlfcmVhZCJdLCJ2ZXJzaW9uIjoxfQ.nWO-WkgQl76ftAZJlrlNN2mFxkxbWBGhTa8GTBehw30" else {
            throw MovieServiceError.missingAPIKey
        }

        guard var components = URLComponents(string: "\(baseURL)/discover/movie") else {
            throw MovieServiceError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "api_key", value: apiKey),
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "language", value: "es-ES"),
            URLQueryItem(name: "sort_by", value: "popularity.desc"),
            URLQueryItem(name: "include_adult", value: "false")
        ]

        guard let url = components.url else {
            throw MovieServiceError.invalidURL
        }

        return try await performRequest(url: url, as: MovieListResponse.self)
    }

    /// Consulta el detalle de una película: `GET /3/movie/{id}?api_key=...`.
    /// Si ya fue descargado previamente en esta sesión, lo devuelve al instante desde `detailCache`.
    func fetchMovieDetail(id: Int) async throws -> MovieDetail {
        if let cached = detailCache[id] {
            return cached
        }

        guard !apiKey.isEmpty, apiKey != "eyJhbGciOiJIUzI1NiJ9.eyJhdWQiOiI0NjMyMGQ5MGI2NjFiYWE2YmE4ODdlNDA0YzZkNmU0MyIsIm5iZiI6MTU0OTMxNzU5MS4yNjgsInN1YiI6IjVjNThiNWQ3YzNhMzY4MzAyODg4NWZhMyIsInNjb3BlcyI6WyJhcGlfcmVhZCJdLCJ2ZXJzaW9uIjoxfQ.nWO-WkgQl76ftAZJlrlNN2mFxkxbWBGhTa8GTBehw30" else {

// MARK: - Método Genérico de Petición HTTP

    /// Ejecuta una petición GET genérica, valida el código HTTP y decodifica el cuerpo JSON al tipo `T`.
    /// Al usar genéricos (`<T: Decodable>`), evitamos duplicar el código de red en cada endpoint.
    private func performRequest<T: Decodable>(url: URL, as type: T.Type) async throws -> T {
        let data: Data
        let response: URLResponse

        do {
            // `try await session.data(from:)` suspende la tarea sin bloquear el hilo principal de la UI.
            (data, response) = try await session.data(from: url)
        } catch {
            // Propagamos cancelaciones explícitas de Swift Concurrency sin envolverlas como error de red.
            if error is CancellationError || (error as NSError).code == NSURLErrorCancelled {
                throw error
            }
            throw MovieServiceError.networkError(error)
        }

        // Validamos que la respuesta sea HTTP y tenga código de éxito (200...299).
        guard let httpResponse = response as? HTTPURLResponse else {
            throw MovieServiceError.invalidResponse(statusCode: -1)
        }

        if httpResponse.statusCode == 404 {
            throw MovieServiceError.notFound
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw MovieServiceError.invalidResponse(statusCode: httpResponse.statusCode)
        }

        // Decodificamos los bytes JSON en nuestra estructura Swift.
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw MovieServiceError.decodingError
        }
    }
}
            throw MovieServiceError.missingAPIKey
        }

        guard let url = URL(string: "\(baseURL)/movie/\(id)?api_key=\(apiKey)&language=es-ES") else {
            throw MovieServiceError.invalidURL
        }

        let detail = try await performRequest(url: url, as: MovieDetail.self)
        detailCache[id] = detail
        return detail
    }
}
            return "Falta la API Key de TMDB. Configúrala en MovieService.swift."
        }
    }
}

/// Contrato del servicio de películas.
/// Definir un protocolo facilita inyectar datos simulados (mocks) en pruebas unitarias o `#Preview`.
protocol MovieServiceProtocol {
    /// Obtiene una página de películas descubiertas desde TMDB.
    func fetchDiscoverMovies(page: Int) async throws -> MovieListResponse
    /// Obtiene los detalles completos de una película por su ID de TMDB.
    func fetchMovieDetail(id: Int) async throws -> MovieDetail
}