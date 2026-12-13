//
//  SettingsView.swift
//  flake
//
//  Created by Squair on 2026-11-16.
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @State public var qf = PosterFuncs()
    @State public var wf = d0gFuncs()
    @StateObject private var mgr = Man.shared
    var body: some View {
        NavigationStack{
            Form{
                Section(header: Text("Logs")){
                    
                        LogView()
                            .buttonStyle(.plain)
                            .modifier(TerminalPlatter())
                }
                Section(header: Text("Cache Settings")){
                    TextField("PosterBoard Container Path", text: $mgr.pbpath, axis: .vertical).lineLimit(2)
                    
                    Button("Update Path"){
                        if mgr.pbpath == ""{
                            UserDefaults.standard.removeObject(forKey: "com.apple.PosterBoard")
                            return
                        }
                        wf.save("com.apple.PosterBoard", mgr.pbpath)
                    }.disabled(mgr.pbpath.isEmpty)
                    
                    Button("Fetch Path"){
                        _=wf.reachContainers(skipcheck: true)
                    }
                }
                Section(header: Text("PosterBoard Settings")){
                    
                    Button("Reset Collections",role: .destructive){
                        _=wf.reachContainers(skipcheck: true)
                        let e = mgr.pbpath + mgr.pbextension
                        let dir = URL(fileURLWithPath: e, isDirectory: true)
                        do{
                            for folders in try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil){
                                try FileManager.default.removeItem(at: folders)
                            }
                            print("[RM] reset collections")
                        }catch{
                            print("[RM] can't reset collections: \(error.localizedDescription)")
                        }
                    }.disabled(mgr.pbpath.isEmpty)
                    
                    Button("Reset MercuryPoster",role: .destructive){
                        _=wf.reachContainers()
                        let e = mgr.pbpath + mgr.mpextension
                        let dir = URL(fileURLWithPath: e, isDirectory: true)
                        do{
                            for folders in try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil){
                                try FileManager.default.removeItem(at: folders)
                            }
                            print("[RM] reset mercury")
                        }catch{
                            print("[RM] can't reset mercury: \(error.localizedDescription)")
                        }
                    }.disabled(mgr.pbpath.isEmpty)
                    
                    Button("Open PosterBoard"){
                        if let cls = NSClassFromString("LSApplicationWorkspace") as? NSObject.Type,
                           let workspace = cls.perform(NSSelectorFromString("defaultWorkspace"))?.takeUnretainedValue() as? NSObject{
                            _ = workspace.perform(NSSelectorFromString("openApplicationWithBundleID:"), with: "com.apple.PosterBoard")
                           }
                    }
                }
                Section(header: Text("Credits")){
                    CreditsView(name: "Squair", url: "https://github.com/squairdev", desc: "Main developer")
                    CreditsView(name: "lost", url: "https://github.com/lostfnm", desc: "Hotd0g exploit")
                    CreditsView(name: "jailbreakdotparty", url: "https://github.com/jailbreakdotparty", desc: "Logs")
                    CreditsView(name: "roooot", url: "https://github.com/rooootdev", desc: "File picker fix & credits UI")
                    CreditsView(name: "leminlimez", url: "https://github.com/leminlimez", desc: "A lot of the wallpaper explorer's backend and rendering")
                    CreditsView(name: "SerStars", url: "https://github.com/SerStars", desc: "Wallpaper repo")
                }
            }
                .listStyle(.insetGrouped)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(){
                            dismiss()
                        }label: {
                            Image(systemName: "xmark")
                        }
                    }
                }
                .navigationTitle("Settings")
        }
    }
}

#Preview {
    SettingsView().preferredColorScheme(.dark)
}
