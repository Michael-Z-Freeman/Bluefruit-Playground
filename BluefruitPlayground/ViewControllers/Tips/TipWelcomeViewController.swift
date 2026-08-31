//
//  TipWelcomeViewController.swift
//  BluefruitPlayground
//
//  Created by Antonio García on 15/10/2019.
//  Copyright © 2019 Adafruit. All rights reserved.
//

import UIKit
import SceneKit

class TipWelcomeViewController: TipAnimationViewController {
    // The Feather lies in SceneKit's X-Z plane and the Welcome camera looks
    // along Y, so Y is the on-screen rotation axis.
    private static let featherWelcomeOrientation = SCNVector3(0, -Float.pi / 2, 0)

    // UI
    @IBOutlet weak var sceneView: SCNView!

    // Data
    enum AnimationState {
        case reset
        case intro
        case transition
       // case end
    }

    private var animationState = AnimationState.reset {
        didSet {
            DLog("welcome animationState: \(animationState)")
        }
    }

    /// The imported board keeps its fixed text-upright orientation. The wrapper
    /// owns Welcome-only animation so that presentation rotations cannot be
    /// confused with the board's model/sensor coordinate system.
    private var boardNode: SCNNode!
    private var presentationNode: SCNNode!

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()

        // Show the Feather Sense as the app's pre-connection board visual. The
        // connected board is still selected later from BLE manufacturer data.
        let scene = AdafruitBoard.defaultFeatherSenseScene()

        guard let boardNode = scene.rootNode.childNode(withName: "root", recursively: false) else {
            DLog("Welcome scene has no root board node; cannot render Feather model")
            return
        }
        self.boardNode = boardNode
        DLog("Welcome Feather model root is ready; child count: \(boardNode.childNodes.count)")

        let presentationNode = SCNNode()
        presentationNode.name = "feather-welcome-presentation"
        scene.rootNode.addChildNode(presentationNode)
        presentationNode.addChildNode(boardNode)
        self.presentationNode = presentationNode

        // Setup scene
        sceneView.scene = scene
        if let camera = scene.rootNode.childNode(withName: "camera", recursively: true) {
            sceneView.pointOfView = camera
            DLog("Welcome Feather camera assigned to SCNView")
        } else {
            DLog("Welcome scene has no camera node")
        }
        sceneView.autoenablesDefaultLighting = true
        sceneView.isUserInteractionEnabled = false
        sceneView.rendersContinuously = true    // to avoid problems with SCActions in completionBlocks https://stackoverflow.com/questions/56189836/in-scenekit-scnaction-hangs-when-called-from-completion-handler-of-runaction

        // The original animation used large scene-unit offsets for clue.scn.
        // The Feather USDZ uses real metre units, so those values would move it
        // several metres off camera. Start it framed by the USDZ camera instead.
        presentationNode.position = SCNVector3(0, 0, 0)
        presentationNode.scale = SCNVector3(1, 1, 1)
        presentationNode.eulerAngles = SCNVector3(0, 0, 0)
        boardNode.eulerAngles = Self.featherWelcomeOrientation
    }

    // MARK: - Animations
    private func resetIntro() {
        animationState = .reset

        sceneView.alpha = 1
        sceneView.transform = .identity

        presentationNode.opacity = 1
        presentationNode.removeAllActions()
        presentationNode.removeAllAnimations()
        presentationNode.position = SCNVector3(0, 0, 0)
        presentationNode.scale = SCNVector3(1, 1, 1)
        presentationNode.eulerAngles = SCNVector3(0, 0, 0)
        boardNode.eulerAngles = Self.featherWelcomeOrientation
    }

    private func animateIntro() {
        animationState = .intro

        let appearAction = SCNAction.group([
            //SCNAction.fadeIn(duration: 1),
            SCNAction.scale(to: 1, duration: 2),
            SCNAction.move(to: SCNVector3(0, 0, 0), duration: 2),
            //SCNAction.rotateTo(x: 90, y: 0, z: 0, duration: 2)
        ])
//        appearAction.timingMode = .easeOut

        presentationNode.runAction(appearAction, forKey: "intro") {
            self.presentationNode.runAction(
                SCNAction.repeatForever(SCNAction.rotateBy(x: -2 * .pi, y: 0, z: 0, duration: 30)),
                forKey: "welcome-idle"
            )
        }
    }

    private func animateTransition() {
        animationState = .transition
    }

    /*
    private func animateEnd() {
        resetIntro()
        animationState = .end
    }*/

    // MARK: - Actions
    override func setAnimationProgress(_ progress: CGFloat) {
       // DLog("welcome progress: \(progress)")
        /*
        if animationState != .end && progress >= 1 {
            animateEnd()
        }
        else {*/
            switch animationState {
            case .reset:
                animateIntro()

            case .intro:
                if progress > 0 {
                    animateTransition()
                }

            case .transition:
                if progress < 0 {
                    resetIntro()
                    animateIntro()
                } else {
                    // If coming from intro, stop the animations and restore the rotation
                    let isTransitioningFromIntro = presentationNode.action(forKey: "intro") != nil
                    if isTransitioningFromIntro {
                        presentationNode.removeAction(forKey: "intro")
                        self.presentationNode.runAction(
                            SCNAction.repeatForever(SCNAction.rotateBy(x: 0, y: -2 * .pi, z: 0, duration: 30)),
                            forKey: "welcome-idle"
                        )
                    }

                    // Transition state
                    /*
                    self.circuitNode.opacity = (1-progress)
                    let scale = (1-progress)*0.5 + 0.5
                    self.circuitNode.scale = SCNVector3(scale, scale, scale)
                    self.circuitNode.position = SCNVector3(progress * -4, 0, 0)
                    */

                    // Transition (dissappearing)
                    sceneView.alpha = 1-progress
                    sceneView.transform = CGAffineTransform(translationX: -(progress) * self.view.bounds.width, y: (progress) * self.view.bounds.height)
                }

                /*
            case .end:
                if progress <= 0 {
                    resetIntro()
                    animateIntro()
                }
            }*/
        }
    }

}
