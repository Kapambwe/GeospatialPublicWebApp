using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using GeospatialPublicWebApp.Contracts;
using CompanyApp.Shared.Geospatial.Contracts;

namespace GeospatialPublicWebApp.Services.Http;

/// <summary>Applies the platform HTTP boundary to every typed geospatial client.</summary>
public sealed class GeospatialGatewayResilienceHandler : DelegatingHandler
{
    private const int MaxAttempts = 2;
    private static readonly TimeSpan[] Backoff = [TimeSpan.FromMilliseconds(200)];

    protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
    {
        request.Headers.TryAddWithoutValidation(GeospatialPlatformContract.CorrelationHeader, Guid.NewGuid().ToString("N"));
        request.Headers.TryAddWithoutValidation(GeospatialPlatformContract.ContractVersionHeader, GeospatialPlatformContract.Version);

        for (var attempt = 0; ; attempt++)
        {
            HttpResponseMessage response;
            try
            {
                response = await base.SendAsync(request, cancellationToken);
            }
            catch (HttpRequestException) when (attempt < MaxAttempts - 1 && IsRetryable(request) && request.Content is null)
            {
                await Task.Delay(Backoff[attempt], cancellationToken);
                continue;
            }

            if (!IsRetryable(response) || attempt >= MaxAttempts - 1)
            {
                if (!response.IsSuccessStatusCode && response.StatusCode != HttpStatusCode.NotModified)
                    throw await GeospatialGatewayException.CreateAsync(response, cancellationToken);
                return response;
            }

            response.Dispose();
            await Task.Delay(Backoff[attempt], cancellationToken);
        }
    }

    private static bool IsRetryable(HttpRequestMessage request) => request.Method == HttpMethod.Get || request.Method == HttpMethod.Head;
    private static bool IsRetryable(HttpResponseMessage response) => response.StatusCode is HttpStatusCode.RequestTimeout or (HttpStatusCode)429 || (int)response.StatusCode >= 500;
}

public sealed class GeospatialGatewayException : HttpRequestException
{
    public GeoProblemDetails? Problem { get; }

    private GeospatialGatewayException(GeoProblemDetails? problem, HttpStatusCode status, string message)
        : base(message, null, status) => Problem = problem;

    public static async Task<GeospatialGatewayException> CreateAsync(HttpResponseMessage response, CancellationToken cancellationToken)
    {
        GeoProblemDetails? problem = null;
        try { problem = await response.Content.ReadFromJsonAsync<GeoProblemDetails>(cancellationToken: cancellationToken); }
        catch (JsonException) { }
        var message = problem?.Detail ?? $"The geospatial gateway returned {(int)response.StatusCode} ({response.ReasonPhrase}).";
        return new GeospatialGatewayException(problem, response.StatusCode, message);
    }
}
