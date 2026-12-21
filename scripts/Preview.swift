// Offscreen website artwork. Compile with the app sources except AccountsView and QuotaApp.
import SwiftUI
import AppKit

@main struct Preview {
    @MainActor static func main() throws {
        _ = NSApplication.shared
        if let font = QuotaResources.bundle.url(forResource: "Geist-Regular", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil)
        }
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = T3Store(source: T3Source(directory: root, localAccounts: LocalAccounts(directory: root), cursorDatabase: root, homeDirectory: root))
        store.accounts = []
        store.limitAccounts = [:]
        func pool(_ provider: T3Provider, _ hours: Int, _ rows: [(String, Double)]) -> T3Pool {
            T3Pool(driver: provider.driver, windows: rows.map { label, remaining in
                let segment = T3Segment(key: provider.rawValue, name: provider.label, remaining: remaining, used: 100-remaining,
                    reset: T3Date.iso(Date().addingTimeInterval(Double(hours*3600+300))), refill: 0, credits: provider == .codex ? 2 : 0)
                return T3PoolWindow(id: label, label: label, remaining: remaining, segments: [segment])
            })
        }
        store.pools = [pool(.codex,151,[("Weekly",86)]),pool(.claude,148,[("Weekly",72),("Weekly · Opus",61)]),
                       pool(.cursor,477,[("Cursor Models",93),("Other Models",0)])]
        let rows: [(String,String,[Double],[Double])] = [
            ("claude","Fable 5.2",[234,1460,6292,16742,25346],[182,1420,6500,17760,24360]),
            ("codex","GPT-6.3 Astra",[126,1248,3850,13460,20480],[380,3150,9490,32200,51000]),
            ("cursor","Composer 2.5",[94,510,1832,4730,6912],[245,1610,5400,15490,23970]),
            ("claude","Opus 5.5",[58,350,1176,3060,4595],[138,910,3310,8930,11900]),
            ("codex","GPT-6.2 Sol",[23,186,692,2039,3140],[154,1450,5130,15620,22720])
        ]
        let output = URL(fileURLWithPath: CommandLine.arguments[1])
        for (i,days) in T3Store.ranges.enumerated() {
            store.days = days
            let models = rows.map { T3ModelTotals(model:$0.1,provider:$0.0,costUsd:$0.2[i]/100,totalTokens:$0.3[i]*1000,unpricedRecords:0,records:1) }
            let cost = models.reduce(0){$0+$1.costUsd}
            let tokens = models.reduce(0){$0+$1.totalTokens}
            let providers = ["codex","claude","cursor"].map { name in
                let subset = models.filter{$0.provider == name}
                let usd = subset.reduce(0){$0+$1.costUsd}
                let count = subset.reduce(0){$0+$1.totalTokens}
                return T3ProviderTotals(provider:name,costUsd:usd,totalTokens:count,records:subset.count,sessions:subset.count*(i+1),costShare:usd/cost,tokenShare:count/tokens)
            }
            store.summary = T3Summary(costUsd:cost,totalTokens:tokens,records:5,sessions:5*(i+1),providers:providers,models:models,costQuality:T3CostQuality(providerReportedShare:1,modelPricedShare:0,unpricedShare:0,cacheSavingsUsd:0))
            for metric in T3Metric.allCases where metric != .limits || days == 30 {
                store.metric = metric
                let host = NSHostingView(rootView: PanelView(store:store,close:{}))
                let window = NSWindow(contentRect:NSRect(x:-10000,y:-10000,width:400,height:665),styleMask:.borderless,backing:.buffered,defer:false)
                window.contentView = host
                host.frame = NSRect(origin:.zero,size:host.fittingSize)
                host.layoutSubtreeIfNeeded()
                window.display()
                let bitmap = host.bitmapImageRepForCachingDisplay(in:host.bounds)!
                host.cacheDisplay(in:host.bounds,to:bitmap)
                let name = metric == .limits ? "limits" : metric.rawValue.lowercased()+"-\(days)"
                try bitmap.representation(using:.png,properties:[:])!.write(to:output.appendingPathComponent(name+".png"))
            }
        }
    }
}
