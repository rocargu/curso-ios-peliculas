//  MovieModel.swift
//  CursoIOS
//
//  Modelos de datos (DTOs) que mapean las respuestas JSON de la API de The Movie Database (TMDB):
//  https://developer.themoviedb.org/docs
//
//  Todos los modelos conforman `Decodable` para decodificar JSON automáticamente
//  con `JSONDecoder`, además de `Identifiable` y `Hashable` cuando se muestran en
//  listas o se pasan por navegación (`NavigationStack`).

import Foundation

// MARK: - 1. Respuesta del Listado Descubierto (/3/discover/movie)

/// Representa la respuesta raíz del endpoint `GET /3/discover/movie`.
/// TMDB usa paginación basada en `page` y `results` contiene los filmes de esa página.
nonisolated struct MovieListResponse: Codable, Sendable {
    /// Página actual devuelta por la API.
    let page: Int
    /// Cantidad total de páginas disponibles.
    let totalPages: Int
    /// Cantidad total de resultados encontrados.
    let totalResults: Int
    /// Arreglo con los elementos resumidos de esta página.
    let results: [MovieListItem]

    private enum CodingKeys: String, CodingKey {
        case page
        case totalPages = "total_pages"
        case totalResults = "total_results"
        case results
    }
}

/// Representa un elemento resumido de película del listado.
/// Conforma `Identifiable` (requerido por `ForEach`) y `Hashable` (requerido por `NavigationLink(value:)`).
nonisolated struct MovieListItem: Identifiable, Hashable, Codable, Sendable {
    /// Identificador numérico único de TMDB.
    let id: Int
    /// Título original de la película.
    let title: String
    /// Ruta relativa del póster (ejemplo: "/kH4VdBr4gW1i5dYxV2v8VbMvJzS.jpg").
    /// La URL completa se construye con `ImageConfiguration.baseURL + size + posterPath`.
    let posterPath: String?
    /// Ruta relativa del backdrop (imagen de fondo).
    let backdropPath: String?
    /// Promedio de votos de usuarios (0 a 10).
    let voteAverage: Double
    /// Cantidad de votos recibidos.
    let voteCount: Int
    /// Fecha de estreno en formato ISO (YYYY-MM-DD).
    let releaseDate: String?
    /// IDs de géneros asociados a la película.
    let genreIds: [Int]
    /// Sinopsis breve (puede estar vacío).
    let overview: String?

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case voteAverage = "vote_average"
        case voteCount = "vote_count"
        case releaseDate = "release_date"
        case genreIds = "genre_ids"
        case overview
    }

    /// Título formateado para mostrar en la UI.
    var displayTitle: String {
        title.isEmpty ? "Sin título" : title
    }

    /// Año de extracción de `releaseDate` (ejemplo: "2009").
    var releaseYear: String? {
        guard let releaseDate else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        guard let date = formatter.date(from: releaseDate) else { return nil }
        formatter.dateFormat = "yyyy"
        return formatter.string(from: date)
    }

    /// URL completa del póster en tamaño w500 (estándar de TMDB).
    var posterURL: URL? {
        guard let posterPath else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w500\(posterPath)")
    }

    /// URL completa del backdrop en tamaño w780.
    var backdropURL: URL? {
        guard let backdropPath else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w780\(backdropPath)")
    }
}

// MARK: - 2. Respuesta del Detalle Completo (/3/movie/{movie_id})

/// Representa toda la información detallada de una película individual desde `GET /3/movie/{movie_id}`.
nonisolated struct MovieDetail: Identifiable, Codable, Sendable {
    /// Identificador numérico único de TMDB.
    let id: Int
    /// Título original de la película.
    let title: String
    /// Sinopsis completa.
    let overview: String
    /// Ruta relativa del póster.
    let posterPath: String?
    /// Ruta relativa del backdrop.
    let backdropPath: String?
    /// Promedio de votos (0 a 10).
    let voteAverage: Double
    /// Cantidad de votos.
    let voteCount: Int
    /// Fecha de estreno.
    let releaseDate: String?
    /// Duración en minutos.
    let runtime: Int?
    /// Géneros de la película.
    let genres: [MovieGenre]
    /// Idioma original (ejemplo: "en", "es").
    let originalLanguage: String
    /// Título original.
    let originalTitle: String
    /// Indica si es para adultos.
    let adult: Bool
    /// Vídeo disponible en YouTube/TMDB.
    let video: Bool
    /// Puntuación de popularidad.
    let popularity: Double

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case overview
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case voteAverage = "vote_average"
        case voteCount = "vote_count"
        case releaseDate = "release_date"
        case runtime
        case genres
        case originalLanguage = "original_language"
        case originalTitle = "original_title"
        case adult
        case video
        case popularity
    }

    /// Géneros como cadena separada por comas (ejemplo: "Animation, Fantasy").
    var genresDisplay: String {
        genres.map { $0.name }.joined(separator: ", ")
    }

    /// Año de extracción de `releaseDate`.
    var releaseYear: String? {
        guard let releaseDate else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        guard let date = formatter.date(from: releaseDate) else { return nil }
        formatter.dateFormat = "yyyy"
        return formatter.string(from: date)
    }

    /// Duración formateada como "1h 40m" o nil si no hay dato.
    var runtimeDisplay: String? {
        guard let runtime else { return nil }
        let hours = runtime / 60
        let minutes = runtime % 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }

    /// URL completa del póster en tamaño w500.
    var posterURL: URL? {
        guard let posterPath else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w500\(posterPath)")
    }

    /// URL completa del backdrop en tamaño w780.
    var backdropURL: URL? {
        guard let backdropPath else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w780\(backdropPath)")
    }
}

// MARK: - 4. Datos de ejemplo para #Preview

nonisolated extension MovieListItem {
    /// Película de ejemplo para renderizar `#Preview` al instante (Coraline).
    static let sampleCoraline = MovieListItem(
        id: 13501,
        title: "Coraline",
        posterPath: "/g5bZn3d9tj9i7fEJh7q4qFQ8jW6.jpg",
        backdropPath: "/yJ6F1Yz1eO9K7u4Y5Y2Y3Y4Y5Y6.jpg",
        voteAverage: 7.8,
        voteCount: 5420,
        releaseDate: "2009-02-06",
        genreIds: [16, 14],
        overview: "Wandering her ramshackle old house in her boring new town, a young girl discovers a hidden door to a strangely idealized version of her life that ..."
    )

    /// Película de ejemplo para renderizar `#Preview` al instante (The Nightmare Before Christmas).
    static let sampleNightmare = MovieListItem(
        id: 170,
        title: "The Nightmare Before Christmas",
        posterPath: "/4Zq8B4tQ7Q2Y4W1Y3Y4Y5Y6Y7Y8.jpg",
        backdropPath: "/h1J6F1Yz1eO9K7u4Y5Y2Y3Y4Y5Y.jpg",
        voteAverage: 8.0,
        voteCount: 4210,
        releaseDate: "1993-10-29",
        genreIds: [16, 10751, 14, 35],
        overview: "Jack Skellington, the Pumpkin King of Halloween Town, discovers Christmas Town and decides to bring Christmas to his home."
    )

    /// Película de ejemplo para renderizar `#Preview` al instante (Halloween).
    static let sampleHalloween = MovieListItem(
        id: 359,
        title: "Halloween",
        posterPath: "/y7Qv1GZ6Q2Y3Y4Y5Y6Y7Y8Y9Y0.jpg",
        backdropPath: "/t4J6F1Yz1eO9K7u4Y5Y2Y3Y4Y5Y.jpg",
        voteAverage: 6.9,
        voteCount: 3100,
        releaseDate: "1978-10-25",
        genreIds: [27, 9648, 53],
        overview: "Fifteen years after murdering his sister on Halloween night 1963, Michael Myers escapes from a mental hospital and returns to the small town of Haddonfield, Illinois to kill again."
    )

    /// Lista de ejemplo para las `#Preview`.
    static let sampleList: [MovieListItem] = [
        .sampleCoraline,
        .sampleNightmare,
        .sampleHalloween
    ]
}

nonisolated extension MovieDetail {
    /// Detalle de ejemplo de Coraline para renderizar `#Preview` al instante.
    static let sampleCoraline = MovieDetail(
        id: 13501,
        title: "Coraline",
        overview: "Wandering her ramshackle old house in her boring new town, a young girl discovers a hidden door to a strangely idealized version of her life that ...",
        posterPath: "/g5bZn3d9tj9i7fEJh7q4qFQ8jW6.jpg",
        backdropPath: "/yJ6F1Yz1eO9K7u4Y5Y2Y3Y4Y5Y6.jpg",
        voteAverage: 7.8,
        voteCount: 5420,
        releaseDate: "2009-02-06",
        runtime: 100,
        genres: [
            MovieGenre(id: 16, name: "Animation"),
            MovieGenre(id: 14, name: "Fantasy")
        ],
        originalLanguage: "en",
        originalTitle: "Coraline",
        adult: false,
        video: false,
        popularity: 45.2
    )
}
/// Representa un género de TMDB.
nonisolated struct MovieGenre: Identifiable, Codable, Sendable, Hashable {
    /// Identificador único del género.
    let id: Int
    /// Nombre del género (ejemplo: "Animation", "Fantasy").
    let name: String
}

// MARK: - 3. Configuración de imágenes (/3/configuration)

/// Configuración de imágenes de TMDB para construir URLs de pósters y backdrops.
nonisolated struct ImageConfiguration: Codable, Sendable {
    /// URL base de imágenes de TMDB (ejemplo: "https://image.tmdb.org/t/p/").
    let baseURL: String
    /// Tamaños disponibles para pósters (ejemplo: ["w92", "w154", "w185", "w342", "w500", "w780", "original"]).
    let posterSizes: [String]

    private enum CodingKeys: String, CodingKey {
        case baseURL = "base_url"
        case posterSizes = "poster_sizes"
    }
}