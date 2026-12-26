#if canImport(UIKit)
import Nuke
import SwiftUI
import UIKit
import XCTest
@testable import KsCollectionView

// 枠より小さい中身の置き場 (ルートのヘッダー / フッター・グループの見出し・画像の代わりの表示) を、一覧に載せて
// 確かめる。Android と同じ位置になる。
@MainActor
final class KsNarrowContentPlacementTests: XCTestCase {
    // 応答を返さない取得。表示は読み込み中のまま変わらない。
    private final class HangingDataLoader: DataLoading {
        private struct Task: Cancellable {
            func cancel() {}
        }

        func loadData(
            with request: URLRequest,
            didReceiveData: @escaping (Data, URLResponse) -> Void,
            completion: @escaping (Error?) -> Void
        ) -> any Cancellable {
            Task()
        }
    }

    private typealias Support = KsPagingTestSupport

    // 左右の余白を除いた範囲 (10〜250) の中央。
    private let center: CGFloat = 130

    func test狭いヘッダーとフッターと見出しは余白を除いた範囲の水平中央に置かれる() async throws {
        for paging in [nil, KsPagingState.idle] {
            let controller = makeController(paging: paging)
            let window = Support.show(controller, size: CGSize(width: 300, height: 600))
            defer { window.isHidden = true }
            await Support.waitForItems(2, in: controller)
            await Support.settleLayout(controller)
            for (label, width) in [("ヘッダー", CGFloat(60)), ("見出し", 80), ("フッター", 50)] {
                let frame = try probeFrame(label, in: window)
                XCTAssertEqual(frame.midX, center, accuracy: 1, "\(label) (\(String(describing: paging)))")
                XCTAssertEqual(frame.width, width, accuracy: 1, "\(label) (\(String(describing: paging)))")
            }
        }
    }

    func test小さい読み込み中と失敗の表示は画像の枠の中央に置かれる() async throws {
        let originalPipeline = ImagePipeline.shared
        ImagePipeline.shared = ImagePipeline { $0.dataLoader = HangingDataLoader() }
        defer { ImagePipeline.shared = originalPipeline }
        let controller = makeController(paging: nil)
        let window = Support.show(controller, size: CGSize(width: 300, height: 600))
        defer { window.isHidden = true }
        await Support.waitForItems(2, in: controller)
        await Support.settleLayout(controller)
        for (index, label) in ["読み込み中", "失敗"].enumerated() {
            let slot = try probeFrame(label, in: window)
            let item = try XCTUnwrap(Support.itemFrame(offset: index, in: controller))
            let frame = controller.collectionView.convert(item, to: window)
            XCTAssertEqual(slot.midX, center, accuracy: 1, label)
            XCTAssertEqual(slot.midY, frame.midY, accuracy: 1, label)
            XCTAssertEqual(frame.height, 60, accuracy: 1, "\(label) の画像の枠の高さ")
        }
    }

    private func makeController(paging: KsPagingState?) -> KsCollectionViewController<KsPagingRow> {
        let padding = EdgeInsets(top: 0, leading: 10, bottom: 0, trailing: 50)
        var view = KsCollectionView([KsPagingRow(id: 0), KsPagingRow(id: 1)], contentPadding: padding) { row in
            KsImage(
                row.id == 0 ? .remote(URL(string: "https://example.invalid/a.png")!) : .asset("ks-nonexistent-asset"),
                loading: { Self.probe("読み込み中", width: 30, height: 20) },
                failure: { Self.probe("失敗", width: 30, height: 20) }
            )
            .frame(width: 100, height: 60)
        }
        .header { Self.probe("ヘッダー", width: 60, height: 40) }
        .footer { Self.probe("フッター", width: 50, height: 40) }
        .groups(by: \.group) { _, _ in Self.probe("見出し", width: 80, height: 30) }
        if let paging {
            view = view.paging(paging, onLoadMore: {})
        }
        return KsCollectionViewController(configuration: view.configuration)
    }

    private static func probe(_ label: String, width: CGFloat, height: CGFloat) -> some View {
        Color.clear
            .frame(width: width, height: height)
            .background(KsPagingProbeRepresentable(label: label))
    }

    // 目印のついた中身の、ウインドウの中の位置。
    private func probeFrame(_ label: String, in window: UIWindow) throws -> CGRect {
        func find(_ view: UIView) -> UIView? {
            if let probe = view as? KsPagingProbeView, probe.label == label { return probe }
            return view.subviews.lazy.compactMap(find).first
        }
        let probe = try XCTUnwrap(find(window), "\(label) が表示されていません")
        return probe.convert(probe.bounds, to: window)
    }
}
#endif
