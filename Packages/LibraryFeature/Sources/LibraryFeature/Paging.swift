enum Paging {
    static func count<Item>(of items: [Item], size: Int) -> Int {
        max(1, (items.count + size - 1) / size)
    }

    static func page<Item>(_ index: Int, of items: [Item], size: Int) -> [Item] {
        guard !items.isEmpty else {
            return []
        }
        let pages = count(of: items, size: size)
        let start = ((index % pages) + pages) % pages * size
        return Array(items[start..<min(start + size, items.count)])
    }
}
