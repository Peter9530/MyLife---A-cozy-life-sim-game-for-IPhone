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

    /// Soap bubbles rising from something being scrubbed.
    static func soapBubbles(at point: CGPoint, in parent: SKNode, count: Int = 8) {
        let emitter = SKEmitterNode()
        emitter.particleTexture = HouseArt.soapBubble()
        emitter.particleBirthRate = 400
        emitter.numParticlesToEmit = count
        emitter.particleLifetime = 1.0
        emitter.particleLifetimeRange = 0.4
        emitter.particlePositionRange = CGVector(dx: 70, dy: 40)
        emitter.emissionAngle = .pi / 2
        emitter.emissionAngleRange = .pi * 0.8
        emitter.particleSpeed = 150
        emitter.particleSpeedRange = 80
        emitter.yAcceleration = 60
        emitter.particleAlphaSequence = SKKeyframeSequence(keyframeValues: [0.0, 1.0, 0.9, 0.0], times: [0, 0.1, 0.7, 1])
        emitter.particleScale = 0.5
        emitter.particleScaleRange = 0.35
        emitter.particleScaleSpeed = 0.3
        emitter.position = point
        emitter.zPosition = 60
        parent.addChild(emitter)
        emitter.run(.sequence([.wait(forDuration: 2), .removeFromParent()]))
    }

    /// A ring of soft dust clouds, used when something is repaired.
    static func poof(at point: CGPoint, in parent: SKNode, spread: CGFloat = 80) {
        let puffs = 9
        for index in 0..<puffs {
            let angle = CGFloat(index) / CGFloat(puffs) * 2 * .pi
            let puff = SKSpriteNode(texture: HouseArt.smokePuff())
            puff.size = CGSize(width: 70, height: 70)
            puff.position = point
            puff.zPosition = 70
            puff.setScale(0.5)
            puff.alpha = 0.95
            parent.addChild(puff)
            let move = SKAction.moveBy(x: cos(angle) * spread, y: sin(angle) * spread * 0.7, duration: 0.45)
            move.timingMode = .easeOut
            puff.run(.sequence([
                .group([move, .scale(to: 1.4, duration: 0.45), .sequence([.wait(forDuration: 0.15), .fadeOut(withDuration: 0.3)])]),
                .removeFromParent(),
            ]))
        }
    }

    /// Little hearts floating up from a happy pet.
    static func hearts(at point: CGPoint, in parent: SKNode, count: Int = 6) {
        let emitter = SKEmitterNode()
        emitter.particleTexture = HouseArt.heartParticle()
        emitter.particleBirthRate = 30
        emitter.numParticlesToEmit = count
        emitter.particleLifetime = 1.3
        emitter.particleLifetimeRange = 0.3
        emitter.particlePositionRange = CGVector(dx: 40, dy: 10)
        emitter.emissionAngle = .pi / 2
        emitter.emissionAngleRange = .pi / 3
        emitter.particleSpeed = 90
        emitter.particleSpeedRange = 30
        emitter.particleAlphaSequence = SKKeyframeSequence(keyframeValues: [0.0, 1.0, 1.0, 0.0], times: [0, 0.15, 0.7, 1])
        emitter.particleScale = 0.55
        emitter.particleScaleRange = 0.2
        emitter.particleColor = PaletteUI.coral
        emitter.particleColorBlendFactor = 1
        emitter.position = point
        emitter.zPosition = 60
        parent.addChild(emitter)
        emitter.run(.sequence([.wait(forDuration: 2.5), .removeFromParent()]))
    }

    /// One "z" drifting up from a sleeping pet.
    static func sleepyZ(at point: CGPoint, in parent: SKNode) {
        let label = SKLabelNode(text: "z")
        label.fontName = "AvenirNext-Heavy"
        label.fontSize = 30
        label.fontColor = .white
        label.position = point
        label.zPosition = 60
        label.alpha = 0
        label.setScale(0.6)
        parent.addChild(label)
        let rise = SKAction.moveBy(x: 24, y: 50, duration: 1.8)
        rise.timingMode = .easeOut
        label.run(.sequence([
            .group([rise, .scale(to: 1.2, duration: 1.8), .sequence([.fadeIn(withDuration: 0.3), .wait(forDuration: 0.9), .fadeOut(withDuration: 0.6)])]),
            .removeFromParent(),
        ]))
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

    /// Reduce Motion is on: idle bobbing, pulsing and shaking stand still (they wait just as long instead,
    /// so a `repeatForever` around them never spins on a zero-length action).
    static var reduceMotion: Bool { UIAccessibility.isReduceMotionEnabled }

    /// Gentle up-and-down bob.
    static func bob(distance: CGFloat = 10, duration: TimeInterval = 0.7) -> SKAction {
        if reduceMotion { return .wait(forDuration: duration) }
        let up = SKAction.moveBy(x: 0, y: distance, duration: duration)
        up.timingMode = .easeInEaseOut
        let down = SKAction.moveBy(x: 0, y: -distance, duration: duration)
        down.timingMode = .easeInEaseOut
        return .repeatForever(.sequence([up, down]))
    }

    /// Soft breathing scale pulse.
    static func pulse(to scale: CGFloat = 1.08, duration: TimeInterval = 1.2) -> SKAction {
        if reduceMotion { return .wait(forDuration: duration) }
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
        if reduceMotion { return .wait(forDuration: 0.26) }
        return .sequence([
            .rotate(toAngle: amount, duration: 0.05),
            .rotate(toAngle: -amount, duration: 0.08),
            .rotate(toAngle: amount * 0.6, duration: 0.07),
            .rotate(toAngle: 0, duration: 0.06),
        ])
    }
}
