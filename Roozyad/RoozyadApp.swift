import SwiftUI
import UniformTypeIdentifiers
import UIKit

let brand = Color(red: 0.35,green: 0.25,blue: 0.58)
let paper = Color(red: 0.97,green: 0.96,blue: 0.99)
let lilac = Color(red: 0.94,green: 0.91,blue: 0.98)
let rose = Color(red: 0.64,green: 0.23,blue: 0.40)
let ink = Color(red: 0.15,green: 0.13,blue: 0.21)

// Screenshot mode is compiled only in Debug, never in the distributed Release app.
enum ScreenshotMode {
    static var page: String? {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let value = args.first(where: { $0.hasPrefix("roozyad-screenshot=") }) {
            return String(value.dropFirst("roozyad-screenshot=".count))
        }
        if let i = args.firstIndex(of: "--roozyad-screenshot"), args.indices.contains(i+1) { return args[i+1] }
        #endif
        return nil
    }
    static var enabled: Bool { page != nil }
    static var tab: Int {
        switch page {
        case "greeting": return 1
        case "settings": return 2
        default: return 0
        }
    }
}

@main struct RoozyadApp: App {
    @StateObject private var store = Store()
    @Environment(\.scenePhase) private var phase
    @StateObject private var updates = UpdateChecker()
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(store).environmentObject(updates).environment(\.layoutDirection,.rightToLeft).preferredColorScheme(.light).tint(brand)
                .onAppear { store.schedule() }
                .task { await updates.check() }
                .onChange(of: phase) { value in
                    if value == .active {
                        store.schedule()
                        Task { await updates.check() }
                    }
                }
        }
    }
}
struct RootView: View {
    @EnvironmentObject var store: Store
    @State private var selectedTab = ScreenshotMode.tab
    @EnvironmentObject private var updates: UpdateChecker
    @Environment(\.openURL) private var openURL
    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView().tabItem { Label("مناسبت‌ها",systemImage:"calendar") }.tag(0)
            GreetingView().tabItem { Label("پیام مناسبت",systemImage:"envelope.badge") }.tag(1)
            SettingsView().tabItem { Label("امکانات",systemImage:"slider.horizontal.3") }.tag(2)
        }.alert("نسخه جدید روزیاد",isPresented: $updates.showUpdate) {
            Button("بعداً",role:.cancel) {}
            Button("به‌روزرسانی") { openStorePage(openURL) }
        } message: {
            Text("نسخه جدید روزیاد در سیبچه منتشر شده است. برای دریافت نسخه جدید، به سیبچه بروید.")
        }.alert("روزیاد",isPresented: Binding(get:{store.error != nil},set:{ if !$0 { store.error = nil } })) { Button("باشه",role:.cancel) {} } message: { Text(store.error ?? "") }
    }
}
func eventIcon(_ type: String) -> String {
    switch type { case "تولد": return "birthday.cake"; case "سالگرد ازدواج", "سالگرد عقد": return "heart.circle"; case "سالگرد نامزدی": return "heart"; case "سالگرد درگذشت": return "candle"; default: return "calendar.badge.clock" }
}
struct Tile: View {
    var icon: String
    var body: some View { Image(systemName:icon).font(.system(size:20,weight:.medium)).foregroundStyle(brand).frame(width:42,height:42).background(lilac,in:RoundedRectangle(cornerRadius:13)) }
}
struct Banner: View {
    var title: String; var subtitle: String; var icon: String
    private var illustrationName: String {
        switch icon {
        case "envelope.open": return "art_letter"
        case "calendar.badge.checkmark": return "art_settings"
        default: return "art_calendar"
        }
    }
    var body: some View {
        HStack(spacing:16) {
            VStack(alignment:.leading,spacing:6) { Text(title).font(.title2.bold()); Text(subtitle).font(.subheadline).foregroundStyle(Color.white.opacity(0.9)) }.frame(maxWidth:.infinity,alignment:.leading)
            Image(illustrationName).resizable().scaledToFit().frame(width:112,height:100).accessibilityHidden(true)
        }.foregroundStyle(.white).padding(18).background(LinearGradient(colors:[brand,Color(red:0.24,green:0.15,blue:0.42)],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:24))
    }
}
struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var filters = Filters(anniversaries: ScreenshotMode.page == "filter")
    @State private var editor: Person?
    @State private var deleting: Person?
    @State private var didShowScreenshotEditor = false
    var rows: [Person] { store.people.filter(filters.matches).sorted { Jalali.days($0) < Jalali.days($1) } }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing:12) {
                    Banner(title:rows.first?.name ?? "روزهای مهم، همیشه به یاد",subtitle:rows.first.map { "\(fa(Jalali.days($0))) روز تا \($0.occasion) · \(Jalali.display($0))" } ?? "نزدیک‌ترین مناسبت اینجا نمایش داده می‌شود",icon:"calendar.badge.clock")
                    HStack { Image(systemName:"magnifyingglass"); TextField("جست‌وجوی نام",text:$filters.query).foregroundStyle(ink) }.padding(13).background(.white,in:RoundedRectangle(cornerRadius:14)).foregroundStyle(brand)
                    HStack(spacing:8) {
                        Menu { Button("همه دسته‌بندی‌ها") { filters.category = nil }; ForEach(Array(Set(categories + store.people.map(\.category))).sorted(),id:\.self) { value in Button(value) { filters.category = value } } } label: { filterLabel("دسته‌بندی", filters.category ?? "همه", "person.2") }
                        Menu { Button("همه مناسبت‌ها") { filters.occasion = nil; filters.anniversaries = false }; Button("همه سالگردها") { filters.occasion = nil; filters.anniversaries = true }; ForEach(Array(Set(store.people.map(\.occasion))).sorted(),id:\.self) { value in Button(value) { filters.occasion = value; filters.anniversaries = false } } } label: { filterLabel("نوع مناسبت",filters.anniversaries ? "همه سالگردها" : filters.occasion ?? "همه","calendar") }
                    }
                    HStack { Text("مناسبت‌های من").font(.headline); Spacer(); Text(fa(rows.count)).font(.caption).foregroundStyle(.secondary) }
                    if rows.isEmpty { VStack(spacing:12) { Image(store.people.isEmpty ? "art_first_memory" : "art_no_results").resizable().scaledToFit().frame(width:132,height:118); Text(store.people.isEmpty ? "اولین مناسبت را ثبت کنید" : "مناسبتی پیدا نشد").font(.headline); if store.people.isEmpty { Button("افزودن مناسبت") { add() }.buttonStyle(.borderedProminent).disabled(store.locked) } }.frame(maxWidth:.infinity).padding(30) }
                    LazyVStack(spacing:8) { ForEach(rows) { p in
                        HStack(alignment:.top,spacing:10) {
                            Tile(icon:eventIcon(p.occasion))
                            VStack(alignment:.leading,spacing:3) { Text(p.name).font(.headline).fixedSize(horizontal:false,vertical:true); Text(p.category).font(.caption).foregroundStyle(brand); Text(Jalali.display(p) + (p.occasion == "تولد" ? " · سن جدید: \(fa(Jalali.calendar.component(.year,from:Jalali.next(p))-p.jYear)) سالگی" : "")).font(.caption).foregroundStyle(.secondary); Text(Jalali.days(p) == 0 ? "امروز: \(p.occasion)" : "\(fa(Jalali.days(p))) روز تا \(p.occasion)").font(.subheadline.weight(.semibold)).foregroundStyle(rose); if let note=p.note,!note.isEmpty { Text(note).font(.caption).foregroundStyle(.secondary).lineLimit(2) } }.frame(maxWidth:.infinity,alignment:.leading).contentShape(Rectangle()).onTapGesture { editor=p }
                            Menu { Button("ویرایش") { editor=p }; Button("حذف",role:.destructive) { deleting=p } } label: { Image(systemName:"ellipsis").frame(width:44,height:44).foregroundStyle(brand) }
                        }.padding(12).background(.white,in:RoundedRectangle(cornerRadius:18))
                    } }
                }.padding(16)
            }.background(paper).navigationTitle("روزیاد").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement:.navigationBarTrailing) { Button { add() } label: { Image(systemName:"plus.circle.fill").font(.title2) }.accessibilityLabel("افزودن مناسبت").disabled(store.locked) } }
            .onAppear {
                if ScreenshotMode.page == "editor", !didShowScreenshotEditor {
                    didShowScreenshotEditor = true
                    editor = store.people.first
                }
            }
            .sheet(item:$editor) { p in EditorView(person:p) }
            .confirmationDialog("حذف مناسبت؟",isPresented:Binding(get:{deleting != nil},set:{if !$0 {deleting=nil}}),titleVisibility:.visible,presenting:deleting) { p in Button("حذف \(p.name)",role:.destructive) { store.delete(p); deleting=nil }; Button("انصراف",role:.cancel){} }
        }
    }
    func add() { let now=Jalali.calendar.dateComponents([.year,.month,.day],from:Date()); editor=Person(name:"",jYear:(now.year ?? Jalali.year)-20,jMonth:now.month ?? 1,jDay:now.day ?? 1) }
    func filterLabel(_ title:String,_ value:String,_ icon:String)->some View { HStack { Image(systemName:icon).foregroundStyle(brand); VStack(alignment:.leading,spacing:3) { Text(title).font(.caption).foregroundStyle(.secondary); Text(value).font(.subheadline.bold()).foregroundStyle(brand).fixedSize(horizontal:false,vertical:true) }; Spacer(minLength:2); Image(systemName:"chevron.down").font(.caption2).foregroundStyle(brand) }.padding(10).frame(maxWidth:.infinity,minHeight:50).background(.white,in:RoundedRectangle(cornerRadius:15)) }
}
struct EditorView: View {
    @EnvironmentObject var store:Store
    @Environment(\.dismiss) var dismiss
    @State var person:Person
    @State private var custom=false
    @State private var newType=""
    @State private var validation=""
    var body:some View {
        NavigationStack { Form {
            Section {
                HStack(spacing:12) {
                    Image("art_add").resizable().scaledToFit().frame(width:92,height:82)
                    VStack(alignment:.leading,spacing:5) {
                        Text("افزودن مناسبت").font(.headline).foregroundStyle(ink)
                        Text("یک روز مهم را برای همیشه به یاد بسپار.").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength:0)
                }.padding(.vertical,4)
            }.listRowBackground(lilac)
            Section { TextField("نام و نام خانوادگی",text:$person.name) }
            Section("نوع مناسبت و ارتباط") {
                Picker("نوع مناسبت",selection:$person.occasion) { ForEach(Array(Set(defaultOccasions + store.people.map(\.occasion) + [person.occasion])).sorted(),id:\.self) { Text($0).tag($0) } }
                Button("افزودن مناسبت دلخواه") { newType=""; custom=true }
                Picker("دسته‌بندی",selection:$person.category) { ForEach(Array(Set(categories+[person.category])).sorted(),id:\.self) { Text($0).tag($0) } }
            }
            Section("تاریخ شمسی") {
                Picker("سال",selection:$person.jYear) { ForEach(Array((Jalali.year-120...Jalali.year).reversed()),id:\.self) { Text(fa($0)).tag($0) } }
                Picker("ماه",selection:$person.jMonth) { ForEach(1...12,id:\.self) { Text(months[$0-1]).tag($0) } }
                Picker("روز",selection:$person.jDay) { ForEach(1...max(1,Jalali.length(person.jYear,person.jMonth)),id:\.self) { Text(fa($0)).tag($0) } }
            }
            Section("یادداشت (اختیاری)") { TextField("یادداشت",text:Binding(get:{person.note ?? ""},set:{person.note=$0.isEmpty ? nil : $0}),axis:.vertical).lineLimit(2...5) }
            if !validation.isEmpty { Text(validation).foregroundStyle(rose) }
        }.scrollContentBackground(.hidden).background(paper).navigationTitle(person.id==0 ? "افزودن مناسبت":"ویرایش مناسبت").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement:.cancellationAction) { Button("انصراف") { dismiss() } }; ToolbarItem(placement:.confirmationAction) { Button("ذخیره") { person.name=person.name.trimmingCharacters(in:.whitespacesAndNewlines); if !Jalali.valid(person) { validation="نام و تاریخ معتبر وارد کنید." } else if store.save(person) { dismiss() } else { validation="ذخیره انجام نشد." } } } }
        .onChange(of:person.jMonth) { _ in clampDay() }.onChange(of:person.jYear) { _ in clampDay() }
        .alert("مناسبت دلخواه",isPresented:$custom) { TextField("نام مناسبت",text:$newType); Button("انتخاب") { let v=newType.trimmingCharacters(in:.whitespacesAndNewlines); if !v.isEmpty {person.occasion=v} }; Button("انصراف",role:.cancel){} }
        }
    }
    func clampDay(){person.jDay=min(person.jDay,max(1,Jalali.length(person.jYear,person.jMonth)))}
}
struct GreetingView:View {
    @EnvironmentObject var store:Store
    @State private var selected:Int64?
    @State private var index=0
    @State private var message=""
    @State private var copied=false
    var person:Person? {store.people.first{$0.id==selected}}
    var body:some View { NavigationStack { ScrollView { VStack(alignment:.leading,spacing:14) {
        Banner(title:"کلمات ماندگار",subtitle:"با یک پیام، روز عزیزانتان را زیباتر کنید.",icon:"envelope.open")
        Menu { ForEach(store.people) { p in Button("\(p.name) · \(p.occasion)") { selected=p.id; index=0; refresh() } } } label: { selector("برای چه کسی؟",person?.name ?? "ابتدا یک مناسبت ثبت کنید", "person.2") }.disabled(store.people.isEmpty)
        Menu { if let p=person { ForEach(messages(p).indices,id:\.self) { i in Button(messages(p)[i].0) {index=i;refresh()} } } } label: { selector("چه نوع پیامی؟",person.map{messages($0)[min(index,messages($0).count-1)].0} ?? "انتخاب سبک پیام", "text.bubble") }.disabled(person==nil)
        VStack(alignment:.leading,spacing:8) { Text("متن پیام شما").font(.headline); Text("برای شخصی‌سازی روی متن بزنید.").font(.caption).foregroundStyle(.secondary); TextEditor(text:$message).frame(minHeight:155).scrollContentBackground(.hidden).padding(5).background(paper,in:RoundedRectangle(cornerRadius:12)).disabled(person==nil); Text("\(fa(message.count)) نویسه").font(.caption).foregroundStyle(.secondary) }.padding(16).background(.white,in:RoundedRectangle(cornerRadius:20))
        ShareLink(item:message) { Label("اشتراک‌گذاری پیام",systemImage:"square.and.arrow.up").frame(maxWidth:.infinity) }.buttonStyle(.borderedProminent).controlSize(.large).disabled(message.isEmpty || person==nil)
        Button { UIPasteboard.general.string=message;copied=true } label:{ Label(copied ? "کپی شد":"کپی متن پیام",systemImage:"doc.on.doc").frame(maxWidth:.infinity) }.buttonStyle(.bordered).controlSize(.large).disabled(message.isEmpty || person==nil)
    }.padding(16) }.background(paper).navigationTitle("پیام مناسبت").navigationBarTitleDisplayMode(.inline).onAppear { reconcile() }.onChange(of:store.people) { _ in reconcile() }.onChange(of:message){_ in copied=false} } }
    func reconcile(){if person==nil {selected=store.people.first?.id;index=0;refresh()}}
    func refresh(){if let p=person {let options=messages(p);index=min(index,options.count-1);message=options[index].1} else {message=""}}
    func selector(_ title:String,_ detail:String,_ icon:String)->some View { HStack {Tile(icon:icon);VStack(alignment:.leading,spacing:4){Text(title).font(.caption).foregroundStyle(.secondary);Text(detail).font(.headline).foregroundStyle(ink)};Spacer();Image(systemName:"chevron.down").foregroundStyle(brand)}.padding(14).background(lilac,in:RoundedRectangle(cornerRadius:18)) }
}
struct JSONDocument:FileDocument {
    static var readableContentTypes:[UTType]{[.json]}
    var data:Data
    init(data:Data=Data()){self.data=data}
    init(configuration:ReadConfiguration)throws{guard let data=configuration.file.regularFileContents else{throw BackupError.invalid};self.data=data}
    func fileWrapper(configuration:WriteConfiguration)throws->FileWrapper{FileWrapper(regularFileWithContents:data)}
}
struct SettingsView:View {
    @EnvironmentObject var store:Store
    @EnvironmentObject private var updates: UpdateChecker
    @Environment(\.openURL) private var openURL
    @State private var config=ReminderSettings()
    @State private var exporting=false
    @State private var importing=false
    @State private var document=JSONDocument()
    @State private var pending:[Person]?
    var body:some View { NavigationStack { Form {
        Section { Banner(title:"روزیاد",subtitle:"روزهای مهم، همیشه به یاد",icon:"calendar.badge.checkmark") }
        Section("یادآوری‌ها") { Toggle("فعال‌سازی یادآوری",isOn:$config.enabled);Toggle("یادآوری روز مناسبت",isOn:$config.sameDay);Stepper("\(fa(config.advance)) روز قبل",value:$config.advance,in:1...30);Picker("ساعت",selection:$config.hour){ForEach(0..<24,id:\.self){Text(fa($0)).tag($0)}};Picker("دقیقه",selection:$config.minute){ForEach(0..<60,id:\.self){Text(fa($0)).tag($0)}};Button("ذخیره و درخواست اجازه اعلان") {store.saveSettings(config)};Text("به دلیل محدودیت iOS نزدیک‌ترین یادآوری‌ها برنامه‌ریزی می‌شوند؛ برای تازه شدن برنامه‌ریزی، برنامه را مرتب باز کنید.").font(.caption).foregroundStyle(.secondary) }
        Section("پشتیبان‌گیری و بازیابی") { Button {do{document=JSONDocument(data:try Backup.encode(store.people));exporting=true}catch{store.error=error.localizedDescription}} label:{Label("ذخیره فایل پشتیبان",systemImage:"square.and.arrow.up")}.disabled(store.locked);Button{importing=true}label:{Label("بازیابی فایل اندروید یا آیفون",systemImage:"square.and.arrow.down")}.disabled(store.locked) }
        Section("معرفی روزیاد") {
            Button { openStorePage(openURL) } label: { Label("روزیاد در سیبچه",systemImage:"storefront") }
            ShareLink(item:"روزیاد؛ یادآور تولد، سالگرد و مناسبت‌های عزیزان.\n\(StoreLinks.sibche.absoluteString)") {
                Label("اشتراک‌گذاری برنامه",systemImage:"square.and.arrow.up")
            }
            Button { Task { await updates.check(manual:true) } } label: { Label("بررسی به‌روزرسانی",systemImage:"arrow.clockwise") }
        }
        Section("درباره برنامه") {
            Text("نسخه \(StoreLinks.installedVersion)")
            Text("آفلاین و بدون تبلیغات")
        }
    }.scrollContentBackground(.hidden).background(paper).navigationTitle("امکانات").navigationBarTitleDisplayMode(.inline).onAppear{config=store.settings}
    .alert("به‌روزرسانی",isPresented:$updates.showCheckResult) {
        Button("باشه",role:.cancel) {}
    } message: { Text(updates.checkResult) }
    .fileExporter(isPresented:$exporting,document:document,contentType:.json,defaultFilename:"roozyad-backup"){ result in if case .failure(let e)=result{store.error=e.localizedDescription} }
    .fileImporter(isPresented:$importing,allowedContentTypes:[.json]){ result in do { let url=try result.get();let access=url.startAccessingSecurityScopedResource();defer{if access{url.stopAccessingSecurityScopedResource()}};pending=try Backup.decode(Data(contentsOf:url)) }catch{store.error=error.localizedDescription} }
    .confirmationDialog("بازیابی اطلاعات",isPresented:Binding(get:{pending != nil},set:{if !$0{pending=nil}}),titleVisibility:.visible,presenting:pending){rows in Button("افزودن بدون حذف اطلاعات") {store.restore(rows,replace:false);pending=nil};Button("جایگزینی تمام اطلاعات فعلی",role:.destructive){store.restore(rows,replace:true);pending=nil};Button("انصراف",role:.cancel){} } message:{rows in Text("\(fa(rows.count)) مناسبت آماده بازیابی است.")}
    } }
}
