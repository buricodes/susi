public enum GraphicsBackend: String, CaseIterable, Codable, Sendable {
    case wined3d
    case dxmt
    case d3dmetal
    case dxvk
}
