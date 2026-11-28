import CasePaths
import Testing
import URLRouting

struct OutputInferenceTests {
  @Test
  func oneOfInfersOutputFromRoute() throws {
    let router = SiteRouter()
    #expect(try router.match(path: "/") == .home)
    #expect(try router.match(path: "/account") == .account(.index))
    #expect(try router.match(path: "/account/delete") == .account(.delete))
    #expect(try router.path(for: .account(.delete)) == "/account/delete")
  }

  @Test
  func multipleStatements() throws {
    let router = Parse(input: URLRequestData.self) {
      Path { "points" }
      Route(.memberwise(Point.init(x:y:))) {
        Path { Int.parser() }
        Query { Field("y") { Int.parser() } }
      }
    }
    #expect(try router.match(path: "/points/1?y=2") == Point(x: 1, y: 2))
    #expect(try router.path(for: Point(x: 3, y: 4)) == "/points/3?y=4")
  }
}

@CasePathable
private enum SiteRoute: Equatable {
  case account(AccountRoute)
  case home
}

@CasePathable
private enum AccountRoute: Equatable {
  case delete
  case index
}

private struct Point: Equatable {
  var x: Int
  var y: Int
}

private struct SiteRouter: ParserPrinter {
  var body: some Router<SiteRoute> {
    OneOf {
      Route(.case(\.home))
      Route(.case(\.account)) {
        Path { "account" }
        OneOf {
          Route(.case(\.index))
          Route(.case(\.delete)) {
            Path { "delete" }
          }
        }
      }
    }
  }
}
