import Benchmark
import CasePaths
import Foundation
import OrderedCollections
import URLRouting

#if canImport(FoundationNetworking)
  import FoundationNetworking
#endif

/// This benchmark demonstrates how you can build a URL request router that can transform an input
/// request into a more well-structured data type, such as an enum. We build a router that can
/// recognize one of 5 routes for a website.
let routingSuite = BenchmarkSuite(name: "Routing") { suite in
  if #available(macOS 10.13, *) {
    #if compiler(>=5.5)
      let encoder = JSONEncoder()
      encoder.outputFormatting = .sortedKeys

      let commentsRouter: some Router<CommentsRoute> = OneOf {
        Route(.case(\.post)) {
          Method.post
          Body(.json(Comment.self, encoder: encoder))
        }

        Route(.case(\.show)) {
          Query {
            Field("count", default: 10) { Digits() }
          }
        }
      }

      let episodeRouter: some Router<EpisodeRoute> = OneOf {
        Route(EpisodeRoute.show)

        Route(.case(\.comments)) {
          Path { From(.utf8) { "comments".utf8 } }

          commentsRouter
        }
      }

      let episodesRouter: some Router<EpisodesRoute> = OneOf {
        Route(EpisodesRoute.index)

        Route(.case(\.episode)) {
          Path { Digits() }

          episodeRouter
        }
      }

      let router: some Router<AppRoute> = OneOf {
        Route(AppRoute.home)

        Route(AppRoute.contactUs) {
          Path { From(.utf8) { "contact-us".utf8 } }
        }

        Route(.case(\.episodes)) {
          Path { From(.utf8) { "episodes".utf8 } }

          episodesRouter
        }
      }

      let requests = [
        URLRequestData(),
        URLRequestData(path: "/contact-us"),
        URLRequestData(path: "/episodes"),
        URLRequestData(path: "/episodes/1"),
        URLRequestData(path: "/episodes/1/comments"),
        URLRequestData(path: "/episodes/1/comments", query: ["count": ["20"]]),
        URLRequestData(
          method: "POST",
          path: "/episodes/1/comments",
          body: .init(#"{"commenter":"Blob","message":"Hi!"}"#.utf8)
        ),
      ]

      var output: [AppRoute]!
      var expectedOutput: [AppRoute] = [
        .home,
        .contactUs,
        .episodes(.index),
        .episodes(.episode(id: 1, route: .show)),
        .episodes(.episode(id: 1, route: .comments(.show(count: 10)))),
        .episodes(.episode(id: 1, route: .comments(.show(count: 20)))),
        .episodes(
          .episode(id: 1, route: .comments(.post(.init(commenter: "Blob", message: "Hi!"))))),
      ]
      suite.benchmark("Parser") {
        output = try requests.map {
          var input = $0
          return try router.parse(&input)
        }
      } tearDown: {
        precondition(output == expectedOutput)
        precondition(requests == output.map { try! router.print($0) })
      }
    #endif
  }
}

@CasePathable
private enum AppRoute: Equatable {
  case home
  case contactUs
  case episodes(EpisodesRoute)
}
@CasePathable
private enum EpisodesRoute: Equatable {
  case index
  case episode(id: Int, route: EpisodeRoute)
}
@CasePathable
private enum EpisodeRoute: Equatable {
  case show
  case comments(CommentsRoute)
}
@CasePathable
private enum CommentsRoute: Equatable {
  case post(Comment)
  case show(count: Int)
}
private struct Comment: Codable, Equatable {
  let commenter: String
  let message: String
}
