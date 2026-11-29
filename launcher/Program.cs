using System;
using System.IO;
using System.Linq;
using System.Diagnostics;
using System.Net.Http;
using System.Threading.Tasks;
using System.IO.Compression;
using System.Net.Http.Headers;
using System.Security.Cryptography;
using System.Text.Json;

var launchUri = args.FirstOrDefault(arg => arg.StartsWith("dynamix://", StringComparison.OrdinalIgnoreCase));
var launchIndex = Array.FindIndex(args, arg => arg.Equals("--dynamix-url", StringComparison.OrdinalIgnoreCase));
if (launchIndex >= 0 && launchIndex + 1 < args.Length)
    launchUri = args[launchIndex + 1];

var cache = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "DynaMix");
var temp = Path.Combine(Path.GetTempPath(), "DynaMix-" + Guid.NewGuid().ToString("N"));
Directory.CreateDirectory(cache);
Directory.CreateDirectory(temp);

using var http = new HttpClient { Timeout = TimeSpan.FromMinutes(5) };
http.DefaultRequestHeaders.UserAgent.Add(new ProductInfoHeaderValue("DynaMix-Bootstrapper", "1"));

var githubApi = "https://api.github.com/repos/jjs082214-coder/DynaMix/releases/latest";
var mirror = "https://dynamix.gt.tc/downloads";
var versionPath = Path.Combine(temp, "version.json");
var dmdPath = Path.Combine(temp, "dmd.zip");
var packageLoaded = false;
try
{
    using var response = await http.GetAsync(githubApi);
    response.EnsureSuccessStatusCode();
    using var document = JsonDocument.Parse(await response.Content.ReadAsByteArrayAsync());
    Uri? dmdUrl = null;
    Uri? versionUrl = null;
    foreach (var asset in document.RootElement.GetProperty("assets").EnumerateArray())
    {
        var name = asset.GetProperty("name").GetString();
        var url = asset.GetProperty("browser_download_url").GetString();
        if (name == "dmd.zip") dmdUrl = new Uri(url!);
        if (name == "version.json") versionUrl = new Uri(url!);
    }
    if (dmdUrl is not null && versionUrl is not null)
    {
        await DownloadAsync(http, versionUrl, versionPath);
        await DownloadAsync(http, dmdUrl, dmdPath);
        packageLoaded = true;
    }
}
catch (HttpRequestException) { }
catch (JsonException) { }
catch (TaskCanceledException) { }

if (!packageLoaded)
{
    try
    {
        await DownloadAsync(http, new Uri(mirror + "/version.json"), versionPath);
        await DownloadAsync(http, new Uri(mirror + "/dmd.zip"), dmdPath);
        packageLoaded = true;
    }
    catch (HttpRequestException) { }
    catch (TaskCanceledException) { }
}

if (!packageLoaded)
{
    var bundled = Path.Combine(AppContext.BaseDirectory, "bootstrap");
    var bundledVersion = Path.Combine(bundled, "version.json");
    var bundledDmd = Path.Combine(bundled, "dmd.zip");
    if (!File.Exists(bundledVersion) || !File.Exists(bundledDmd))
        throw new FileNotFoundException("No release, mirror, or bundled DynaMix package is available.");
    File.Copy(bundledVersion, versionPath, true);
    File.Copy(bundledDmd, dmdPath, true);
}

using var manifestDocument = JsonDocument.Parse(await File.ReadAllBytesAsync(versionPath));
var root = manifestDocument.RootElement;
var version = root.GetProperty("version").GetString() ?? "0.1.0";
var expectedHash = root.GetProperty("sha256").GetString()?.Replace("sha256:", "", StringComparison.OrdinalIgnoreCase).Trim();

using var sha = SHA256.Create();
string actualHash;
await using (var dmdStream = File.OpenRead(dmdPath))
{
    actualHash = Convert.ToHexString(await sha.ComputeHashAsync(dmdStream)).ToLowerInvariant();
}
if (expectedHash is null || expectedHash.Length != 64 || !expectedHash.All(Uri.IsHexDigit) ||
    !actualHash.Equals(expectedHash, StringComparison.OrdinalIgnoreCase))
{
    throw new InvalidOperationException("SHA-256 mismatch. Refusing to extract dmd.zip.");
}

var extract = Path.Combine(cache, "v-" + Sanitize(version));
if (Directory.Exists(extract))
    Directory.Delete(extract, true);
Directory.CreateDirectory(extract);
ZipFile.ExtractToDirectory(dmdPath, extract, true);

var client = Directory.EnumerateFiles(extract, "DynaMix.exe", SearchOption.AllDirectories).FirstOrDefault();
if (client is null)
    throw new FileNotFoundException("DynaMix.exe was not found in dmd.zip.");

var info = new ProcessStartInfo
{
    FileName = client,
    UseShellExecute = false
};
Directory.Delete(temp, true);
if (!string.IsNullOrWhiteSpace(launchUri))
{
    info.ArgumentList.Add("--");
    info.ArgumentList.Add("--dynamix-url");
    info.ArgumentList.Add(launchUri);
}
Process.Start(info);

static async Task DownloadAsync(HttpClient http, Uri uri, string path)
{
    using var response = await http.GetAsync(uri);
    response.EnsureSuccessStatusCode();
    await using var source = await response.Content.ReadAsStreamAsync();
    await using var target = File.Create(path);
    await source.CopyToAsync(target);
}

static string Sanitize(string value)
{
    foreach (var invalid in Path.GetInvalidFileNameChars())
        value = value.Replace(invalid, '-');
    return value;
}
