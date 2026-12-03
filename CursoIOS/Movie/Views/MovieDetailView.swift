//  MovieDetailView.swift
//  CursoIOS
//
//  Pantalla de detalle de una película con información completa y acciones de favorito.

import SwiftUI

struct MovieDetailView: View {
    @StateObject private var viewModel: MovieDetailViewModel
    @EnvironmentObject private var favoritesStore: MovieFavoritesStore
    @State private var isDetailLoaded: Bool = false

    @MainActor
    init(movie: MovieListItem, viewModel: MovieDetailViewModel? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel ?? MovieDetailViewModel(listItem: movie))
    }

    private var isFavorite: Bool { favoritesStore.isFavorite(id: viewModel.listItem.id) }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                headerSection
                detailContentCard.offset(y: -20)
            }
        }
        .background(Color(.systemGroupedBackground))
        .ignoresSafeArea(edges: .top)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { withAnimation(.spring(response: 0.32, dampingFraction: 0.55)) {
                    favoritesStore.toggleFavorite(id: viewModel.listItem.id)
                } } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.body.weight(.bold))
                        .foregroundStyle(isFavorite ? .red : .white)
                }
            }
        }
        .task { await viewModel.loadDetail(); isDetailLoaded = true }
    }
    private var headerSection: some View {
        ZStack(alignment: .bottomLeading) {
            if let backdropURL = viewModel.detail?.backdropURL ?? viewModel.listItem.backdropURL {
                AsyncImage(url: backdropURL) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: { Color(.tertiarySystemGroupedBackground) }
                .frame(height: 260).clipped()
            } else { Color(.tertiarySystemGroupedBackground).frame(height: 260) }
            LinearGradient(colors: [.clear, .black.opacity(0.8)], startPoint: .center, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill").font(.system(size: 14, weight: .bold)).foregroundStyle(.yellow)
                        Text(String(format: "%.1f / 5", viewModel.detail?.voteAverage ?? viewModel.listItem.voteAverage / 2))
                            .font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                    }.padding(.horizontal, 8).padding(.vertical, 4).background(.black.opacity(0.6), in: Capsule())
                    if let year = viewModel.detail?.releaseYear ?? viewModel.listItem.releaseYear {
                        Text(year).font(.subheadline.weight(.medium)).foregroundStyle(.white.opacity(0.9))
                    }
                    if let runtime = viewModel.detail?.runtimeDisplay {
                        Text("· \(runtime)").font(.subheadline.weight(.medium)).foregroundStyle(.white.opacity(0.9))
                    }
                    if let genres = viewModel.detail?.genresDisplay {
                        Text("· \(genres)").font(.subheadline.weight(.medium)).foregroundStyle(.white.opacity(0.9)).lineLimit(1)
                    }
                }
                Spacer(minLength: 8)
                Text(viewModel.detail?.title ?? viewModel.listItem.displayTitle)
                    .font(.title2.weight(.bold)).foregroundStyle(.white).lineLimit(3)
            }.padding(16)
        }
    }

    private var detailContentCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top, spacing: 16) {
                if let posterURL = viewModel.detail?.posterURL ?? viewModel.listItem.posterURL {
                    AsyncImage(url: posterURL) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: { Color(.tertiarySystemGroupedBackground) }
                    .frame(width: 100, height: 150).cornerRadius(12)
                } else { Color(.tertiarySystemGroupedBackground).frame(width: 100, height: 150).cornerRadius(12) }
                VStack(alignment: .leading, spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(viewModel.detail?.title ?? viewModel.listItem.displayTitle)
                            .font(.title3.weight(.bold)).foregroundStyle(.primary)
                        HStack(spacing: 6) {
                            if let year = viewModel.detail?.releaseYear ?? viewModel.listItem.releaseYear {
                                Text(year).font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                            }
                            if let runtime = viewModel.detail?.runtimeDisplay {
                                Text("· \(runtime)").font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                            }
                        }
                        HStack(spacing: 6) {
                            HStack(spacing: 4) {
                                Image(systemName: "star.fill").font(.system(size: 12, weight: .bold)).foregroundStyle(.yellow)
                                Text("\(String(format: "%.1f", viewModel.detail?.voteAverage ?? viewModel.listItem.voteAverage / 2))")
                                    .font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                            }
                            if let genres = viewModel.detail?.genresDisplay {
                                Text("· \(genres)").font(.subheadline.weight(.medium)).foregroundStyle(.secondary).lineLimit(2)
                            }
                        }
                    }
                    Text(viewModel.detail?.overview ?? viewModel.listItem.overview ?? "Sinopsis no disponible.")
}

#Preview("Detalle Coraline - Claro") {
    NavigationStack {
        MovieDetailView(movie: .sampleCoraline,
            viewModel: MovieDetailViewModel(listItem: .sampleCoraline, preloadedDetail: .sampleCoraline, isPreviewMode: true))
    }
    .environmentObject(MovieFavoritesStore(initialFavorites: [13501]))
    .preferredColorScheme(.light)
}

#Preview("Detalle Coraline - Oscuro") {
    NavigationStack {
        MovieDetailView(movie: .sampleCoraline,
            viewModel: MovieDetailViewModel(listItem: .sampleCoraline, preloadedDetail: .sampleCoraline, isPreviewMode: true))
    }
    .environmentObject(MovieFavoritesStore())
    .preferredColorScheme(.dark)
}
                        .font(.body).foregroundStyle(.secondary).lineLimit(nil).fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
            }
            VStack(spacing: 12) {
                Button { } label: {
                    Text("Mark as watched").font(.headline.weight(.semibold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(.orange, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                Button { favoritesStore.toggleFavorite(id: viewModel.listItem.id) } label: {
                    Text(isFavorite ? "Remove from list" : "Add to list")
                        .font(.headline.weight(.semibold)).foregroundStyle(.primary)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
                }
            }
        }
        .padding(20)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
    }
}