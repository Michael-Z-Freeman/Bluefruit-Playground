//
//  AdafruitBoard+Assets.swift
//  BluefruitPlayground
//
//  Created by Antonio García on 12/03/2020.
//  Copyright © 2020 Adafruit. All rights reserved.
//

import UIKit
import SceneKit

extension AdafruitBoard {
    
    var assetScene: SCNScene? {
        let scene: SCNScene?
        switch model {
        case .circuitPlaygroundBluefruit?:
            scene = SCNScene(named: "cpb.scn")
        case .clue_nRF52840?:
            scene = SCNScene(named: "clue.scn")
        case .feather_nRF52840_sense?:
            scene = AdafruitBoard.defaultFeatherSenseScene()
        default:
            scene = nil
        }

        scene?.background.contents = UIColor.clear

        return scene
    }

    /// Frames the real-scale Feather asset exported from Blender. The exported
    /// camera is positioned for Blender's working scale, whereas SceneKit uses
    /// metres; without this adjustment the 50.8 mm board is effectively invisible.
    /// The visual shown before a board is connected, and the Feather scene used
    /// after its manufacturer data is detected.
    static func defaultFeatherSenseScene() -> SCNScene {
        guard let scene = SCNScene(named: "Sense Feather nRF52840.usdz") else {
            DLog("Feather USDZ could not be loaded; using fallback scene")
            return AdafruitBoard().featherSenseFallbackScene()
        }

        prepareFeatherSenseScene(scene)
        configureFeatherSenseCamera(in: scene)
        scene.background.contents = UIColor.clear
        logFeatherSenseScene(scene)
        return scene
    }

    /// The app rotates a node named "root" for live sensor data. Blender's
    /// USDZ also puts its authoring camera and light below that node, which makes
    /// them rotate with the board. Move those scene-only nodes out so the camera
    /// remains fixed while the Feather rotates.
    private static func prepareFeatherSenseScene(_ scene: SCNScene) {
        guard let boardRoot = scene.rootNode.childNode(withName: "root", recursively: false) else {
            DLog("Feather USDZ has no direct root node")
            return
        }

        let sceneNodes = boardRoot.childNodes.filter { node in
            node.name == "Camera" || node.name == "Light" || node.camera != nil || node.light != nil
        }
        for node in sceneNodes {
            scene.rootNode.addChildNode(node)
        }

        // Blender exported the board with its origin near one corner. Centre the
        // SceneKit pivot so the board remains framed and sensor rotations occur
        // around its physical centre rather than that corner.
        let bounds = boardRoot.boundingBox
        let centre = SCNVector3(
            (bounds.min.x + bounds.max.x) / 2,
            (bounds.min.y + bounds.max.y) / 2,
            (bounds.min.z + bounds.max.z) / 2
        )
        boardRoot.pivot = SCNMatrix4MakeTranslation(centre.x, centre.y, centre.z)

        DLog("Feather USDZ prepared: moved \(sceneNodes.count) camera/light node(s); centred pivot at \(centre)")
    }

    private static func configureFeatherSenseCamera(in scene: SCNScene) {
        let cameraNode = scene.rootNode.childNode(withName: "Camera", recursively: true)
            ?? scene.rootNode.childNode(withName: "camera", recursively: true)
            ?? SCNNode()

        if cameraNode.parent == nil {
            scene.rootNode.addChildNode(cameraNode)
        }

        let camera = cameraNode.camera ?? SCNCamera()
        // Match the original clue.scn Welcome camera's perspective lens. Its
        // position cannot be reused: CLUE was authored in legacy scene units,
        // whereas this Feather USDZ uses metre-scale geometry.
        camera.usesOrthographicProjection = false
        camera.fieldOfView = 60
        camera.zNear = 0.001
        camera.zFar = 10
        cameraNode.camera = camera
        cameraNode.name = "camera"
        // The board root has been pivot-centred, so frame its origin. Use a
        // look-at constraint rather than Blender/SceneKit Euler-angle conversion.
        let target = SCNNode()
        target.name = "feather-camera-target"
        target.position = SCNVector3(0, 0, 0)
        scene.rootNode.addChildNode(target)
        let lookAt = SCNLookAtConstraint(target: target)
        lookAt.isGimbalLockEnabled = true
        cameraNode.constraints = [lookAt]
        cameraNode.position = SCNVector3(0, 0.05, 0)

        let ambientLight = SCNLight()
        ambientLight.type = .ambient
        ambientLight.intensity = 1_000
        let ambientLightNode = SCNNode()
        ambientLightNode.name = "feather-ambient-light"
        ambientLightNode.light = ambientLight
        scene.rootNode.addChildNode(ambientLightNode)
    }

    private static func logFeatherSenseScene(_ scene: SCNScene) {
        let topLevelNames = scene.rootNode.childNodes.map { $0.name ?? "<unnamed>" }.joined(separator: ", ")
        let boardRoot = scene.rootNode.childNode(withName: "root", recursively: false)
        let camera = scene.rootNode.childNode(withName: "camera", recursively: true)
        DLog("Feather USDZ loaded. Top-level nodes: [\(topLevelNames)]. root: \(boardRoot != nil), camera: \(camera != nil)")

        if let boardRoot {
            let bounds = boardRoot.boundingBox
            DLog("Feather board bounds min: \(bounds.min), max: \(bounds.max), child count: \(boardRoot.childNodes.count)")
        }
    }
    
    var assetFrontImage: UIImage? {
        return AdafruitBoard.assetFrontImage(model: model)
    }
    
    static func assetFrontImage(model: BlePeripheral.AdafruitManufacturerData.BoardModel?) -> UIImage? {
        guard let model = model else { return nil }

        var name: String?

        switch model {
        case .circuitPlaygroundBluefruit:
            name = "board_cpb"
        case .clue_nRF52840:
            name = "board_clue_front"
        default:
            name = nil
        }
        
        return name == nil ? nil : UIImage(named: name!)
    }

    /// Used only if the bundled Feather USDZ asset cannot be loaded.
    private func featherSenseFallbackScene() -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = UIColor.clear

        let root = SCNNode()
        root.name = "root"
        scene.rootNode.addChildNode(root)

        let board = SCNBox(width: 0.055, height: 0.003, length: 0.09, chamferRadius: 0.002)
        board.firstMaterial?.diffuse.contents = UIColor(red: 0.04, green: 0.32, blue: 0.19, alpha: 1)
        let boardNode = SCNNode(geometry: board)
        root.addChildNode(boardNode)

        let usb = SCNBox(width: 0.018, height: 0.005, length: 0.008, chamferRadius: 0.001)
        usb.firstMaterial?.diffuse.contents = UIColor.lightGray
        let usbNode = SCNNode(geometry: usb)
        usbNode.position = SCNVector3(0, 0.004, -0.047)
        root.addChildNode(usbNode)

        let sensor = SCNBox(width: 0.012, height: 0.004, length: 0.012, chamferRadius: 0.001)
        sensor.firstMaterial?.diffuse.contents = UIColor.black
        let sensorNode = SCNNode(geometry: sensor)
        sensorNode.position = SCNVector3(0.012, 0.004, 0.008)
        root.addChildNode(sensorNode)

        let camera = SCNCamera()
        camera.orthographicScale = 0.11
        let cameraNode = SCNNode()
        cameraNode.name = "camera"
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 0.12, 0)
        cameraNode.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        scene.rootNode.addChildNode(cameraNode)

        let light = SCNLight()
        light.type = .ambient
        light.intensity = 900
        let lightNode = SCNNode()
        lightNode.light = light
        scene.rootNode.addChildNode(lightNode)
        return scene
    }
}
