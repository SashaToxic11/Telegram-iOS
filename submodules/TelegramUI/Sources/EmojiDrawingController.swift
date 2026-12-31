import Foundation
import UIKit

private let colors: [UIColor] = [.black, .systemRed, .systemPink, .systemOrange, .systemGreen, .systemBlue, .systemPurple]

private final class CanvasView: UIView {
    private var strokes: [(path: UIBezierPath, color: UIColor)] = []
    var color: UIColor = .black

    override func draw(_ rect: CGRect) {
        for stroke in self.strokes {
            stroke.color.setStroke()
            stroke.path.stroke()
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self) else {
            return
        }
        let path = UIBezierPath()
        path.lineWidth = self.color == .white ? 28.0 : 6.0
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        path.move(to: point)
        path.addLine(to: point)
        self.strokes.append((path, self.color))
        self.setNeedsDisplay()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let point = touches.first?.location(in: self) else {
            return
        }
        self.strokes.last?.path.addLine(to: point)
        self.setNeedsDisplay()
    }

    func clear() {
        self.strokes.removeAll()
        self.setNeedsDisplay()
    }
}

final class EmojiDrawingController: UIViewController {
    private let insertEmoji: () -> Void
    private let send: (UIImage) -> Void
    private let canvas = CanvasView()
    private var heart: UIView?

    init(insertEmoji: @escaping () -> Void, send: @escaping (UIImage) -> Void) {
        self.insertEmoji = insertEmoji
        self.send = send
        super.init(nibName: nil, bundle: nil)
        self.modalPresentationStyle = .fullScreen
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func button(_ title: String, size: CGFloat = 17.0, action: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system, primaryAction: UIAction(handler: { _ in action() }))
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: size, weight: .semibold)
        return button
    }

    private func row(_ views: [UIView]) -> UIStackView {
        let stack = UIStackView(arrangedSubviews: views)
        stack.distribution = .equalSpacing
        stack.alignment = .center
        return stack
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.view.backgroundColor = UIColor(white: 0.95, alpha: 1.0)
        self.canvas.backgroundColor = .white
        self.canvas.clipsToBounds = true

        let top = self.row([
            self.button("Закрыть") { [weak self] in self?.dismiss(animated: true) },
            self.button("Просто 🥹") { [weak self] in
                self?.insertEmoji()
                self?.dismiss(animated: true)
            },
            self.button("Отправить") { [weak self] in self?.sendPressed() }
        ])
        var palette: [UIView] = colors.map { color in
            let dot = self.button("●", size: 30.0) { [weak self] in self?.canvas.color = color }
            dot.tintColor = color
            return dot
        }
        palette.append(self.button("Ластик") { [weak self] in self?.canvas.color = .white })
        palette.append(self.button("🗑", size: 24.0) { [weak self] in
            self?.canvas.clear()
            self?.heart?.removeFromSuperview()
            self?.heart = nil
        })
        let heartButton = self.button("💗", size: 48.0) { [weak self] in self?.showHeart() }

        let stack = UIStackView(arrangedSubviews: [top, self.canvas, self.row(palette), heartButton])
        stack.axis = .vertical
        stack.spacing = 12.0
        stack.translatesAutoresizingMaskIntoConstraints = false
        self.view.addSubview(stack)
        let guide = self.view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: guide.topAnchor, constant: 8.0),
            stack.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -8.0),
            stack.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 12.0),
            stack.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -12.0)
        ])
    }

    private func showHeart() {
        self.heart?.removeFromSuperview()
        let label = UILabel()
        label.numberOfLines = 0
        label.textAlignment = .center
        let text = NSMutableAttributedString(string: "💗\n", attributes: [.font: UIFont.systemFont(ofSize: 180.0)])
        text.append(NSAttributedString(string: "Ева, я тебя люблю 🥹", attributes: [.font: UIFont.systemFont(ofSize: 26.0, weight: .bold), .foregroundColor: UIColor.systemPink]))
        label.attributedText = text
        label.frame = self.canvas.bounds
        self.canvas.addSubview(label)
        self.heart = label
        label.alpha = 0.0
        label.transform = CGAffineTransform(scaleX: 0.2, y: 0.2)
        UIView.animate(withDuration: 0.7, delay: 0.0, usingSpringWithDamping: 0.5, initialSpringVelocity: 0.0, options: [], animations: {
            label.alpha = 1.0
            label.transform = .identity
        }, completion: nil)
    }

    private func sendPressed() {
        let renderer = UIGraphicsImageRenderer(bounds: self.canvas.bounds)
        let image = renderer.image { _ in
            self.canvas.drawHierarchy(in: self.canvas.bounds, afterScreenUpdates: true)
        }
        self.send(image)
        self.dismiss(animated: true)
    }
}
