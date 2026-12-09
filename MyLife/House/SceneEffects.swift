import SpriteKit
import UIKit

/// Reusable SpriteKit effects. Sizes are in world units (the camera is zoomed out ~2.5×).
@MainActor
enum SceneEffects {

    /// A burst of sparkles, e.g. when something is cleaned, repaired or collected.
    static func sparkleBurst(at point: CGPoint, in parent: SKNode, count: Int = 28) {
        let emitter = SKEmitterNode()
        emitter.particleTexture = HouseArt.sparkle()
        emitter.particleBirthRate = 900
        emitter.numParticlesToEmit = count
        emitter.particleLifetime = 0.9
        emitter.particleLifetimeRange = 0.4
        emitter.emissionAngleRange = .pi * 2
        emitter.particleSpeed = 420
        emitter.particleSpeedRange = 200
        emitter.yAcceleration = -500
        emitter.particleAlphaSpeed = -1.0
        emitter.particleScale = 0.9
        emitter.particleScaleRange = 0.5
        emitter.particleScaleSpeed = -0.8
        emitter.particleRotationRange = .pi
        emitter.particleRotationSpeed = 3
        emitter.particleColorBlendFactor = 1
        emitter.particleColorSequence = SKKeyframeSequence(
            keyframeValues: [PaletteUI.butter, UIColor.white, PaletteUI.coral],
            times: [0, 0.5, 1]
        )
        emitter.position = point
        emitter.zPosition = 80
        parent.addChild(emitter)
        emitter.run(.sequence([.wait(forDuration: 2), .removeFromParent()]))
    }

    /// Slow floating dust in run-down rooms.
    static func dustMotes(size: CGSize) -> SKEmitterNode {
        let emitter = SKEmitterNode()
        emitter.particleTexture = HouseArt.softDot()
        emitter.particleBirthRate = 3
        emitter.particleLifetime = 7
        emitter.particlePositionRange = CGVector(dx: size.width * 0.9, dy: size.height * 0.8)
        emitter.particleSpeed = 10
        emitter.particleSpeedRange = 6
        emitter.emissionAngle = .pi / 2
        emitter.emissionAngleRange = .pi
        emitter.particleAlpha = 0
        emitter.particleAlphaSequence = SKKeyframeSequence(keyframeValues: [0.0, 0.5, 0.0], times: [0, 0.5, 1])
        emitter.particleScale = 0.4
        emitter.particleScaleRange = 0.2
        emitter.particleColor = UIColor(hex: 0xFFF1D6)
        emitter.particleColorBlendFactor = 1
        emitter.advanceSimulationTime(7)
        return emitter
    }

    /// One soft smoke puff rising from a point (the scene calls this on a timer for the chimney).
    static func smokePuff(from point: CGPoint, in parent: SKNode) {
        let puff = SKSpriteNode(texture: HouseArt.smokePuff())
        puff.size = CGSize(width: 54, height: 54)
        puff.position = point
        puff.alpha = 0
        puff.zPosition = -1
        puff.setScale(0.6)
        parent.addChild(puff)
        let duration = 3.6
        let rise = SKAction.moveBy(x: CGFloat.random(in: 40...90), y: 240, duration: duration)
        rise.timingMode = .easeOut
        let grow = SKAction.scale(to: 2.0, duration: duration)
        let fade = SKAction.sequence([.fadeAlpha(to: 0.75, duration: 0.5), .fadeOut(withDuration: duration - 0.5)])
        puff.run(.sequence([.group([rise, grow, fade]), .removeFromParent()]))
    }

    /// Gentle up-and-down bob.
    static func bob(distance: CGFloat = 10, duration: TimeInterval = 0.7) -> SKAction {
        let up = SKAction.moveBy(x: 0, y: distance, duration: duration)
        up.timingMode = .easeInEaseOut
        let down = SKAction.moveBy(x: 0, y: -distance, duration: duration)
        down.timingMode = .easeInEaseOut
        return .repeatForever(.sequence([up, down]))
    }

    /// Soft breathing scale pulse.
    static func pulse(to scale: CGFloat = 1.08, duration: TimeInterval = 1.2) -> SKAction {
        let grow = SKAction.scale(to: scale, duration: duration)
        grow.timingMode = .easeInEaseOut
        let shrink = SKAction.scale(to: 1, duration: duration)
        shrink.timingMode = .easeInEaseOut
        return .repeatForever(.sequence([grow, shrink]))
    }

    /// Quick squash-and-stretch used as tap feedback.
    static func squash() -> SKAction {
        let squash = SKAction.group([.scaleX(to: 1.12, duration: 0.07), .scaleY(to: 0.88, duration: 0.07)])
        let stretch = SKAction.group([.scaleX(to: 0.95, duration: 0.08), .scaleY(to: 1.06, duration: 0.08)])
        let settle = SKAction.scale(to: 1, duration: 0.1)
        return .sequence([squash, stretch, settle])
    }

    /// Small side-to-side shake (e.g. tapping a locked room).
    static func shake(amount: CGFloat = 0.12) -> SKAction {
        .sequence([
            .rotate(toAngle: amount, duration: 0.05),
            .rotate(toAngle: -amount, duration: 0.08),
            .rotate(toAngle: amount * 0.6, duration: 0.07),
            .rotate(toAngle: 0, duration: 0.06),
        ])
    }
}
