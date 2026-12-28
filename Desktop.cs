using System;
using System.IO;
using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using System.Reflection;
using System.Threading.Tasks;
using Microsoft.Win32;

class Desktop
{
    static readonly string[] Tags = {"ko-KR","zh-CN","zh-TW","ja-JP"};
    const string Advice = "LANG 환경 변수를 지원하는 앱에만 적용됩니다. Windows 코드 페이지는 바뀌지 않습니다.";
    Window window;
    ComboBox language;
    Button go;
    TextBox log;
    string path;
    bool maple, watching;

    T Get<T>(string name) where T:class { return (T)window.FindName(name); }
    void Note(string text)
    {
        log.AppendText(DateTime.Now.ToString("HH:mm:ss") + "   " + text + Environment.NewLine);
        log.ScrollToEnd();
    }

    public Desktop()
    {
        using (var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("Studio.xaml"))
            window = (Window)XamlReader.Load(stream);
        language = Get<ComboBox>("Language");
        language.ItemsSource = new [] {"한국어  ·  ko-KR", "중국어 간체  ·  zh-CN", "중국어 번체  ·  zh-TW", "일본어  ·  ja-JP"};
        language.SelectedIndex = 0;
        log = Get<TextBox>("Log");
        go = Get<Button>("Go");
        Get<TextBlock>("SystemInfo").Text = "x64   /   기본 ACP " + LocaleStudio.GetACP();
        Get<TextBlock>("Hint").Text = Advice;
        Get<Button>("Browse").Click += delegate {
            var dlg = new OpenFileDialog {Filter="Windows 앱|*.exe"};
            if (dlg.ShowDialog(window) == true) Select(dlg.FileName);
        };
        window.Drop += (s,e) => {
            var files = e.Data.GetData(DataFormats.FileDrop) as string[];
            if (files != null && files.Length == 1 && !watching) Select(files[0]);
        };
        go.Click += async delegate { await Launch(); };
        Get<Button>("ConvertFile").Click += delegate { ConvertText(); };
        Note("EXE를 선택하거나 UTF-8 텍스트를 선택한 언어로 변환하세요.");
    }

    static bool IsMaple(string file)
    {
        return String.Equals(Path.GetFileName(file),"MapleStory.exe",StringComparison.OrdinalIgnoreCase);
    }

    void Select(string file)
    {
        var target = Get<TextBlock>("Target");
        go.IsEnabled = false;
        target.Text = "EXE 파일을 선택하세요";
        target.ToolTip = null;
        language.IsEnabled = true;
        go.Content = "언어 설정으로 실행";
        Get<TextBlock>("Hint").Text = Advice;
        try {
            if (!String.Equals(Path.GetExtension(file),".exe",StringComparison.OrdinalIgnoreCase))
                throw new ArgumentException("EXE 파일만 선택할 수 있습니다.");
            string arch = LocaleStudio.Architecture(file);
            path = Path.GetFullPath(file);
            maple = IsMaple(path);
            target.Text = arch + "   /   " + Path.GetFileName(path);
            target.ToolTip = path;
            language.IsEnabled = !maple;
            if (maple) {
                language.SelectedIndex = 0;
                go.Content = "넥슨 열기 및 90초 진단";
                Get<TextBlock>("Hint").Text = "메이플의 코드 페이지는 변경되지 않습니다. 공식 홈페이지에서 게임 시작을 눌러 주세요.";
            }
            go.IsEnabled = true;
            Note(target.Text + " 선택됨");
        } catch(Exception ex) { Note(ex.Message); }
    }

    internal static ProcessStartInfo Prepare(string file, string tag)
    {
        if (IsMaple(file) || Array.IndexOf(Tags,tag) < 0 || !File.Exists(file) ||
            !String.Equals(Path.GetExtension(file),".exe",StringComparison.OrdinalIgnoreCase))
            throw new ArgumentException("실행 대상이나 언어를 확인하세요.");
        var info = new ProcessStartInfo(Path.GetFullPath(file)) { UseShellExecute=false, WorkingDirectory=Path.GetDirectoryName(Path.GetFullPath(file)) };
        string name = tag.Replace('-','_');
        info.EnvironmentVariables["LANG"] = name + ".UTF-8";
        info.EnvironmentVariables["LC_ALL"] = name + ".UTF-8";
        info.EnvironmentVariables["LANGUAGE"] = name + ":" + name.Substring(0,2);
        return info;
    }

    async Task Launch()
    {
        try {
            if (!maple) {
                string tag = Tags[language.SelectedIndex];
                using (var app = Process.Start(Prepare(path,tag)))
                    Note(tag + " 요청 전달 · PID " + app.Id + " · 앱 표시 언어는 직접 확인하세요.");
                return;
            }
            watching = true;
            go.IsEnabled = Get<Button>("Browse").IsEnabled = false;
            var start = DateTime.UtcNow;
            Process.Start(new ProcessStartInfo("https://maplestory.nexon.com/Home/Main"){UseShellExecute=true});
            Note("90초 동안 새 게임 프로세스를 확인합니다.");
            int result = await Task.Run(() => LocaleStudio.Watch(path,start,
                msg => window.Dispatcher.BeginInvoke(new Action(() => Note(msg)))));
            Note(result == 0 ? "클라이언트 감지 기록 있음 · 로그인 여부는 화면에서 확인하세요." : "새 클라이언트 실행을 확인하지 못했습니다.");
        } catch(Exception ex) { Note(ex.Message); }
        finally { watching = false; go.IsEnabled = Get<Button>("Browse").IsEnabled = true; }
    }

    void ConvertText()
    {
        try {
            string tag = Tags[language.SelectedIndex];
            var source = new OpenFileDialog {Filter="텍스트|*.txt;*.csv;*.tsv|모든 파일|*.*"};
            if (source.ShowDialog(window) != true) return;
            var direction = MessageBox.Show(window,"UTF-8 → " + tag + " 로 변환할까요?\n아니요를 누르면 반대로 변환합니다.", "변환 방향",MessageBoxButton.YesNoCancel);
            if (direction == MessageBoxResult.Cancel) return;
            bool encode = direction == MessageBoxResult.Yes;
            var dest = new SaveFileDialog {Title="새 파일로 저장",FileName=Path.GetFileNameWithoutExtension(source.FileName)+"."+(encode?tag:"utf8")+Path.GetExtension(source.FileName)};
            if (dest.ShowDialog(window) != true) return;
            LocaleEngine.ConvertFile(encode?"utf-8":tag,encode?tag:"utf-8",source.FileName,dest.FileName);
            Note("저장 완료 · " + Path.GetFileName(dest.FileName));
        } catch(Exception ex) { Note(ex.Message); }
    }

    [STAThread]
    static int Main(string[] args)
    {
        var app = new Application();
        var ui = new Desktop();
        if (args.Length == 1 && args[0] == "--self-test") {
            ui.window.Show();
            ui.window.UpdateLayout();
            ui.Select(Assembly.GetExecutingAssembly().Location);
            if (!ui.go.IsEnabled || !ui.language.IsEnabled) return 1;
            ui.Select("invalid.txt");
            if (ui.go.IsEnabled) return 2;
            string before = Environment.GetEnvironmentVariable("LANG");
            foreach (string tag in Tags) {
                var info = Prepare(Path.Combine(Environment.SystemDirectory,"cmd.exe"),tag);
                info.Arguments = "/d /c set LANG";
                info.RedirectStandardOutput = true;
                info.CreateNoWindow = true;
                using (var child = Process.Start(info)) {
                    var output = child.StandardOutput.ReadToEnd();
                    if (!output.Contains("LANG=" + tag.Replace('-','_') + ".UTF-8")) return 3;
                }
            }
            string python = Environment.GetEnvironmentVariable("STUDIO_TEST_PYTHON");
            if (!String.IsNullOrEmpty(python)) {
                foreach (var tag in Tags) {
                    var info = Prepare(python, tag);
                    info.Arguments = "-I -X utf8 \"" + Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "language_check.py") + "\" " + tag;
                    info.CreateNoWindow = true;
                    using (var child = Process.Start(info)) {
                        if (!child.WaitForExit(15000) || child.ExitCode != 0) return 6;
                    }
                }
            }
            if (before != Environment.GetEnvironmentVariable("LANG")) return 4;
            ui.Select(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "MapleStory.exe"));
            if (!ui.go.IsEnabled || ui.language.IsEnabled || !ui.maple) return 5;
            ui.window.Close();
            return 0;
        }
        if (args.Length == 1) ui.Select(args[0]);
        return app.Run(ui.window);
    }
}
