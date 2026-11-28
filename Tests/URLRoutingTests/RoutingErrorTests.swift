import CasePaths
import Foundation
import Parsing
import Testing
import URLRouting
import XCTest

struct RoutingErrorTests {
  @Test
  func error() throws {
    let error = try #require(throws: (any Error).self) {
      try SiteRouter().parse(URLRequestData(path: "/123"))
    }

    #expect(
      """
      error: unexpected input
       --> input:1:2
      1 | /123
        |  ^ expected "about-us"
        |  ^ expected "contact-us"
        |  ^ expected end of input
        |  ^ expected "users"
      """ == String(describing: error)
    )
  }
}

@CasePathable
private enum BookRoute {
  case fetch
}
private struct BookRouter: ParserPrinter {
  var body: some Router<BookRoute> {
    Route(.case(\.fetch))
  }
}

private struct Options {
  var sort: Sort = .name
  var direction: Direction = .asc
  var count: Int = 10

  enum Direction: String, CaseIterable, Decodable {
    case asc, desc
  }
  enum Sort: String, CaseIterable, Decodable {
    case name
    case category = "category"
  }
}
@CasePathable
private enum BooksRoute {
  case book(id: UUID, route: BookRoute)
  case search(Options)
}
private struct BooksRouter: ParserPrinter {
  var body: some Router<BooksRoute> {
    OneOf {
      Route(.case(\.book)) {
        Path { UUID.parser() }
        BookRouter()
      }
      Route(.case(\.search)) {
        Path { "search" }
        Parse(.memberwise(Options.init(sort:direction:count:))) {
          Query {
            Field("sort", default: .name) { Options.Sort.parser() }
            Field("direction", default: .asc) { Options.Direction.parser() }
            Field("count", default: 10) { Int.parser() }
          }
        }
      }
    }
  }
}

@CasePathable
private enum UserRoute {
  case books(BooksRoute)
  case fetch
}
private struct UserRouter: ParserPrinter {
  var body: some Router<UserRoute> {
    OneOf {
      Route(.case(\.books)) {
        Path { "books" }
        BooksRouter()
      }

      Route(.case(\.fetch))
    }
  }
}

private struct CreateUser: Codable {
  let bio: String
  let name: String
}
@CasePathable
private enum UsersRoute {
  case create(CreateUser)
  case user(id: Int, route: UserRoute)
}
private struct UsersRouter: ParserPrinter {
  var body: some Router<UsersRoute> {
    OneOf {
      Route(.case(\.create)) {
        Method.post
        Body(.json(CreateUser.self))
      }

      Route(.case(\.user)) {
        Path { Int.parser() }
        UserRouter()
      }
    }
  }
}

@CasePathable
private enum SiteRoute {
  case aboutUs
  case contactUs
  case home
  case users(UsersRoute)
}
private struct SiteRouter: ParserPrinter {
  var body: some Router<SiteRoute> {
    OneOf {
      Route(.case(\.aboutUs)) {
        Path { "about-us" }
      }
      Route(.case(\.contactUs)) {
        Path { "contact-us" }
      }
      Route(.case(\.home))

      Route(.case(\.users)) {
        Path { "users" }
        UsersRouter()
      }
    }
  }
}
