//  MovieService.swift
//  CursoIOS
//
//  Capa de red para TMDB API: https://developer.themoviedb.org/docs
//  ⚠️ Sustituye "TU_API_KEY_AQUI" por tu clave real de TMDB.

import Foundation

enum MovieServiceError: LocalizedError {
    case invalidURL
    case invalidResponse(statusCode: Int)
    case notFound
    case decodingError
    case networkError(Error)
    case missingAPIKey

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "La dirección del servicio no es válida."
        case .invalidResponse(let code): return "Error del servidor (código \(code))."
        case .notFound: return "No se encontró la película solicitada."
        case .decodingError: return "No se pudieron interpretar los datos de TMDB."
        case .networkError: return "No hay conexión a internet o el servidor tardó demasiado."
        case .missingAPIKey: return "Falta la API Key de TMDB. Configúrala en MovieService.swift."
        }
    }
}

protocol MovieServiceProtocol {
    func fetchDiscoverMovies(page: Int) async throws -> MovieListResponse
    func fetchMovieDetail(id: Int) async throws -> MovieDetail
}

final class MovieService: MovieServiceProtocol {
    static let shared = MovieService()
    private let apiKey: String = "eyJhbGciOiJIUzI1NiJ9.eyJhdWQiOiI0NjMyMGQ5MGI2NjFiYWE2YmE4ODdlNDA0YzZkNmU0MyIsIm5iZiI6MTU0OTMxNzU5MS4yNjgsInN1YiI6IjVjNThiNWQ3YzNhMzY4MzAyODg4NWZhMyIsInNjb3BlcyI6WyJhcGlfcmVhZCJdLCJ2ZXJzaW9uIjoxfQ.nWO-WkgQl76ftAZJlrlNN2mFxkxbWBGhTa8GTBehw30"
    private let baseURL = "https://api.themoviedb.org/3"
    private let session: URLSession
    private let decoder = JSONDecoder()
    private var detailCache: [Int: MovieDetail] = [:]

    init(session: URLSession = .shared) { self.session = session }

    func fetchDiscoverMovies(page: Int = 1) async throws -> MovieListResponse {
        guard !apiKey.isEmpty, apiKey != "TU_API_KEY_AQUI" else {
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
        guard let url = components.url else { throw MovieServiceError.invalidURL }
        return try await performRequest(url: url, as: MovieListResponse.self)
    }

    func fetchMovieDetail(id: Int) async throws -> MovieDetail {
        if let cached = detailCache[id] { return cached }
        guard !apiKey.isEmpty, apiKey != "TU_API_KEY_AQUI" else {
            throw MovieServiceError.missingAPIKey
        }
        guard let url = URL(string: "\(baseURL)/movie/\(id)?api_key=\(apiKey)&language=es-ES") else {
            throw MovieServiceError.invalidURL
        }
        let detail = try await performRequest(url: url, as: MovieDetail.self)
        detailCache[id] = detail
        return detail
    }

    private func performRequest<T: Decodable>(url: URL, as type: T.Type) async throws -> T {
        let (data, response) = try await session.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw MovieServiceError.invalidResponse(statusCode: -1)
        }
        if httpResponse.statusCode == 404 { throw MovieServiceError.notFound }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw MovieServiceError.invalidResponse(statusCode: httpResponse.statusCode)
        }
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw MovieServiceError.decodingError
        }
    }
}