using Microsoft.AspNetCore.Components;

namespace GeospatialPublicWebApp.Services;

public sealed class DetailDialogState
{
    public bool IsOpen { get; private set; }
    public string Title { get; private set; } = string.Empty;
    public RenderFragment? Content { get; private set; }
    public event Action? OnChange;

    public void Open(string title, RenderFragment content)
    {
        Title = title;
        Content = content;
        IsOpen = true;
        OnChange?.Invoke();
    }

    public void Close()
    {
        IsOpen = false;
        Content = null;
        OnChange?.Invoke();
    }
}
