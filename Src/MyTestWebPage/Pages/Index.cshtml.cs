using Microsoft.AspNetCore.Mvc.RazorPages;
using QRCoder;

namespace MyTestWebPage.Pages;

public class IndexModel : PageModel
{
    public const string QrTargetUrl = "https://Kanta1573.github.io/MyTestWebPage";

    // URL は固定なので、QR コード画像（PNG の data URI）は起動時に 1 回だけ生成する
    private static readonly string _qrCodeDataUri = CreateQrCodeDataUri(QrTargetUrl);

    public string QrCodeDataUri => _qrCodeDataUri;

    public void OnGet()
    {
    }

    private static string CreateQrCodeDataUri(string text)
    {
        using var generator = new QRCodeGenerator();
        using var data = generator.CreateQrCode(text, QRCodeGenerator.ECCLevel.M);
        var png = new PngByteQRCode(data).GetGraphic(8);
        return "data:image/png;base64," + Convert.ToBase64String(png);
    }
}
