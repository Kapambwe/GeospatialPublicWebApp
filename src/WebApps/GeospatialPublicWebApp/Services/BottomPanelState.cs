using Microsoft.AspNetCore.Components;

namespace GeospatialPublicWebApp.Services;

public sealed record BottomPanelTab(string Id, string Title, RenderFragment Content);

public sealed class BottomPanelState
{
    public bool IsExpanded { get; private set; } = true;
    public RenderFragment? Content { get; private set; }
    public RenderFragment? HeaderContent { get; private set; }
    public IReadOnlyList<BottomPanelTab> Tabs { get; private set; } = [];
    public string? ActiveTabId { get; private set; }
    public event Action? OnChange;

    public void SetContent(RenderFragment? content)
    {
        Tabs = [];
        ActiveTabId = null;
        Content = content;
        HeaderContent = null;
        OnChange?.Invoke();
    }

    public void SetTabs(IReadOnlyList<BottomPanelTab> tabs, string? activeTabId = null, RenderFragment? headerContent = null)
    {
        Tabs = tabs;
        ActiveTabId = activeTabId ?? tabs.FirstOrDefault()?.Id;
        Content = null;
        HeaderContent = headerContent;
        OnChange?.Invoke();
    }

    public void SelectTab(string tabId)
    {
        ActiveTabId = tabId;
        OnChange?.Invoke();
    }

    public void Toggle()
    {
        IsExpanded = !IsExpanded;
        OnChange?.Invoke();
    }

    public void NotifyChanged() => OnChange?.Invoke();
}
