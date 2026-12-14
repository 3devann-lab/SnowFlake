//
//  WallpaperView.swift
//  SnowFlake
//
//  Created by Squair on 2026-11-17.
//

import SwiftUI
import WebKit
import GIFImage

// lots of stuff below is inspired and from https://github.com/leminlimez/Pocket-Poster/blob/main/Pocket%20Poster/Views/NavigatorViews/ExploreView.swift
struct WallpaperView: View{
    @State public var waf = FetchWallpapers()
    @State public var qf = PosterFuncs()
    @State public var walls: [wallpapers] = []
    @State public var query = ""
    @State public var wallType = 0
    @State public var wallDisplay = "custom"
    @StateObject private var mgr = Man.shared
    @State public var isimported = false
    @State private var isalert: isalert?

    var body: some View{
        ZStack {
            WinterBackground()
            ScrollView{
                Text("browse cute community wallpapers, tap one to grab it :3")
                    .font(.footnote).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal).padding(.top, 4)
                Picker("", selection: $wallType){
                    Text("Custom").tag(0)
                    Text("Apple").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .onChange(of: wallType) { _, _ in Haptics.select() }

                if walls.isEmpty{
                    ProgressView()
                        .scaleEffect(1.75)
                        .padding(.top, 60)
                } else{
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 260))]){
                        ForEach(walls){wall in
                            if query == "" || wall.name.lowercased().contains(query.lowercased()) || (wall.authors ?? "").lowercased().contains(query.lowercased()){
                                Walls(wall: wall){
                                    Task{
                                        Haptics.tap()
                                        print("[DW] downloading \(wall.name)")
                                        let success = await DownloadWallpaper(wall)
                                        if success{
                                            isalert = .importyay
                                        } else if !success{
                                            isalert = .importsad
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding()
                }
            }
            .searchable(text: $query)
            .navigationTitle("Explore ❄️")
        }
        .onAppear{
            if walls.isEmpty { loadWallpapers("custom") }
        }
        .onChange(of: wallType){old, new in
            let map = [0: "custom", 1: "apple"]
            wallDisplay = map[new]!
            
            walls = []
            loadWallpapers(wallDisplay)
        }
        .alert(item: $isalert){e in
            switch e{
            case .importyay:
                return Alert(title: Text("got it! ❄️"), message: Text("your new flake is waiting in the Flakes tab :3"), dismissButton: .default(Text("yay")))
            case .importsad:
                return Alert(title: Text("couldn't grab it >_<"), message: Text("check your internet connection and try again!"), dismissButton: .default(Text("okay")))
            case .iPad:
                return Alert(title: Text("iPad heads up"),message: Text("the explore tab isn't fully polished on iPad yet, sorry! you can still use it :3"),dismissButton: .default(Text("got it")))
            }
        }
    }
    
    func loadWallpapers(_ type:String){
        Task{
            if UIDevice.current.userInterfaceIdiom == .pad{
                isalert = .iPad
            }
            walls = await waf.FetchWalls(type)
        }
    }

    @discardableResult
    func DownloadWallpaper(_ wall: wallpapers) async -> Bool{
        await waf.DownloadWallpaper(wall.url, wall.name)
    }
}

struct Walls: View{
    let wall: wallpapers
    let download: () -> Void
    @State public var ispresent = false
    var body: some View{
        let preview = "https://raw.githubusercontent.com/SerStars/Nugget-Wallpapers/refs/heads/main/"+wall.preview
            VStack(spacing: 0){
                ZStack{
                    Color.gray.opacity(0.4)
                    if wall.IsGif(){
                        GIFImage(url: preview, animate: $ispresent)
                            .aspectRatio(contentMode: .fit)
                            .frame(maxWidth: .infinity)
                    } else{
                        AsyncImage(url: URL(string: preview)){ image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(maxWidth: .infinity)
                        } placeholder:{
                            Color.gray
                                .frame(height: 260)
                        }
                    }
                }
                    .cornerRadius(40)
                    .cornerRadius(40)
                    .overlay(alignment: .bottom){
                        Button(action: download){
                            HStack{
                                VStack{
                                    Text(wall.name)
                                        .multilineTextAlignment(.leading)
                                        .fontWeight(.bold)
                                    if wall.authors != nil{
                                        Text(wall.authors!)
                                            .multilineTextAlignment(.leading)
                                    }
                                    if wall.description != nil && wall.preview.contains("apple/"){
                                        Text(wall.description!)
                                            .multilineTextAlignment(.leading)
                                    }
                                }
                                    .padding()
                                Spacer()
                                
                                Image(systemName: "arrow.down.circle")
                                    .resizable()
                                    .padding()
                                    .frame(width: 55, height: 55)
                            }
                                .padding(.horizontal)
                                .foregroundStyle(.white)
                                .glassEffect(.regular.interactive())
                                .padding()
                        }
                    }
        }
        .onAppear{ispresent = true}
        .onDisappear{ispresent = false}
        .frame(minWidth: 260)
        .background(Color(uiColor: .secondarySystemBackground))
        .cornerRadius(50)
        .padding(4)
    }
}

enum isalert: Identifiable{
    case importyay
    case importsad
    case iPad
    
    var id: Self{self}
}

#Preview{
    WallpaperView().preferredColorScheme(.dark)
}
