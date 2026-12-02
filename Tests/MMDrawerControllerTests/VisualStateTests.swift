import XCTest
@testable import MMDrawerController

/// Expected values are computed by hand from the visual state formulas.
final class VisualStateTests: XCTestCase {
    private let accuracy: CGFloat = 0.001
    private var window: UIWindow?
    private var drawer: MMDrawerController!

    override func setUp() {
        super.setUp()
        drawer = MMDrawerController(center: UIViewController(), leftDrawerViewController: UIViewController(), rightDrawerViewController: UIViewController())
        window = HostWindow.show(drawer)
    }

    override func tearDown() {
        window = nil
        super.tearDown()
    }

    private var leftLayer: CALayer { drawer.leftDrawerViewController.view.layer }
    private var rightLayer: CALayer { drawer.rightDrawerViewController.view.layer }

    func testSlideAndScaleLeftHalf() {
        MMDrawerVisualState.slideAndScaleBlock()(drawer, .left, 0.5)
        XCTAssertEqual(leftLayer.transform.m11, 0.95, accuracy: accuracy)
        XCTAssertEqual(leftLayer.transform.m41, 25, accuracy: accuracy)
        XCTAssertEqual(drawer.leftDrawerViewController.view.alpha, 0.5, accuracy: accuracy)
    }

    func testSlideAndScaleRightHalf() {
        MMDrawerVisualState.slideAndScaleBlock()(drawer, .right, 0.5)
        XCTAssertEqual(rightLayer.transform.m41, -25, accuracy: accuracy)
    }

    func testSlideIsParallaxFactorOne() {
        MMDrawerVisualState.slideVisualStateBlock()(drawer, .left, 0.5)
        XCTAssertEqual(leftLayer.transform.m41, -140, accuracy: accuracy)
    }

    func testParallaxFactorTwo() {
        let block = MMDrawerVisualState.parallaxVisualStateBlock(withParallaxFactor: 2)!
        block(drawer, .left, 0.5)
        XCTAssertEqual(leftLayer.transform.m41, -70, accuracy: accuracy)
        block(drawer, .right, 0.5)
        XCTAssertEqual(rightLayer.transform.m41, 70, accuracy: accuracy)
    }

    func testParallaxOvershootLeft() {
        MMDrawerVisualState.parallaxVisualStateBlock(withParallaxFactor: 2)(drawer, .left, 1.2)
        XCTAssertEqual(leftLayer.transform.m11, 1.2, accuracy: accuracy)
        XCTAssertEqual(leftLayer.transform.m41, 33.6, accuracy: accuracy)
    }

    func testSwingingDoorLeftFullyOpen() {
        MMDrawerVisualState.swingingDoorVisualStateBlock()(drawer, .left, 1.0)
        XCTAssertEqual(leftLayer.anchorPoint, CGPoint(x: 1, y: 0.5))
        XCTAssertEqual(leftLayer.transform.m41, 140, accuracy: accuracy)
        XCTAssertTrue(leftLayer.shouldRasterize)
    }

    func testSwingingDoorLeftHalfHasPerspective() {
        MMDrawerVisualState.swingingDoorVisualStateBlock()(drawer, .left, 0.5)
        let angle = -CGFloat.pi / 2 + 0.5 * CGFloat.pi / 2
        XCTAssertEqual(leftLayer.transform.m11, cos(angle), accuracy: accuracy)
        XCTAssertNotEqual(leftLayer.transform.m34, 0, "The perspective (m34) must be applied")
    }

    func testSwingingDoorOvershootRight() {
        MMDrawerVisualState.swingingDoorVisualStateBlock()(drawer, .right, 1.2)
        XCTAssertEqual(rightLayer.anchorPoint, CGPoint(x: 0, y: 0.5))
        XCTAssertEqual(rightLayer.transform.m11, 1.2, accuracy: accuracy)
        XCTAssertEqual(rightLayer.transform.m41, -168, accuracy: accuracy)
    }

    func testObjectiveCRuntimeName() {
        XCTAssertEqual(NSStringFromClass(MMDrawerVisualState.self), "MMDrawerVisualState")
    }
}
