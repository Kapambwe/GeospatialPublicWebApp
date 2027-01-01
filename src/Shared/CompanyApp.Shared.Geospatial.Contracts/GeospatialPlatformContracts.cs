using System.Net;

namespace CompanyApp.Shared.Geospatial.Contracts;

public static class GeospatialPlatformContract
{
    public const string Version = "geospatial.v1";
    public const string CorrelationHeader = "X-Correlation-ID";
    public const string ContractVersionHeader = "X-Geo-Contract-Version";
    public const string IdempotencyHeader = "Idempotency-Key";
}

public static class GeospatialAccessPolicies
{
    public const string AnonymousPublic = "GeospatialAnonymousPublic";
    public const string Analyst = "GeospatialAnalyst";
    public const string DomainOperator = "GeospatialDomainOperator";
    public const string MobileOfficer = "GeospatialMobileOfficer";
    public const string Partner = "GeospatialPartner";
    public const string Researcher = "GeospatialResearcher";
}

public enum GeospatialAudience
{
    Public,
    Partner,
    Analyst,
    LawEnforcement,
    DomainOperator,
    MobileOfficer,
    Researcher,
    Restricted
}

public enum GeospatialGeometryPrivacy
{
    Exact,
    Generalized,
    Administrative,
    H3,
    Aggregated,
    Hidden
}

public sealed record GeospatialSourceSceneReference(
    string Provider, string Collection, string ItemId, string? AssetId = null,
    string? Checksum = null, string? License = null);

public sealed record GeospatialProcessingLineage(
    string ProcessingRunId, string AlgorithmVersion, string ProductVersion,
    DateTimeOffset ProcessedAt, IReadOnlyList<GeospatialSourceSceneReference> SourceScenes,
    string QualityStatus, string? QualityMaskArtifactId = null);

public sealed record GeospatialRasterArtifactReference(
    string ArtifactId, string StorageProvider, string Uri, string MediaType,
    string Crs, int NativeResolutionMeters, string Checksum, long SizeBytes,
    DateTimeOffset CreatedAt, DateTimeOffset? ExpiresAt = null);

public sealed record GeospatialH3Aggregate(
    string H3Cell, int Resolution, string Indicator, decimal Value, string Unit,
    int ObservationCount, string? BoundaryGeoJson, GeospatialGeometryPrivacy GeometryPrivacy,
    GeospatialProcessingLineage Lineage);

public sealed record GeospatialObservation(
    string ObservationId, string Domain, string Indicator, DateTimeOffset ObservedAt,
    DateTimeOffset PublishedAt, string? GeometryJson, GeospatialGeometryPrivacy GeometryPrivacy,
    GeospatialAudience Audience, decimal? Confidence, string? Uncertainty,
    string QualityStatus, int PublicationVersion, GeospatialProcessingLineage Lineage,
    string? Explanation = null, string? Caveat = null);

public static class GeospatialRedaction
{
    public static GeospatialObservation ForAudience(GeospatialObservation observation, GeospatialAudience audience)
    {
        if (audience is not GeospatialAudience.Public and not GeospatialAudience.Partner)
            return observation with { Audience = audience };

        var publicGeometry = observation.GeometryPrivacy is GeospatialGeometryPrivacy.Exact or GeospatialGeometryPrivacy.Hidden
            ? null
            : observation.GeometryJson;
        var privacy = observation.GeometryPrivacy == GeospatialGeometryPrivacy.Exact
            ? GeospatialGeometryPrivacy.Generalized
            : observation.GeometryPrivacy;
        return observation with
        {
            GeometryJson = publicGeometry,
            GeometryPrivacy = privacy,
            Audience = audience,
            Confidence = observation.Confidence,
            Lineage = observation.Lineage with { SourceScenes = [] }
        };
    }
}

public sealed record GeospatialEnvelope<T>(T Data, string ContractVersion = GeospatialPlatformContract.Version, string? CorrelationId = null, string? ETag = null, DateTimeOffset? GeneratedAt = null);
public sealed record GeospatialProblemDetails(string Type, string Title, int Status, string Detail, string Instance, string? CorrelationId = null, IReadOnlyDictionary<string, string[]>? Errors = null);
public sealed record GeospatialPage<T>(IReadOnlyList<T> Items, int Page, int PageSize, int Total, string? Next = null, string? Previous = null);
public sealed record GeospatialArtifactReference(string ArtifactId, string StorageProvider, string Uri, string MediaType, string Checksum, long SizeBytes, DateTimeOffset CreatedAt, DateTimeOffset? ExpiresAt = null);
public sealed record PostGisGeometryReference(string GeometryId, string Table, string Column, string GeometryType, int Srid, int Revision, string PrivacyLevel);
public interface IAuthoritativeGeometryStore
{
    Task<(PostGisGeometryReference Reference, string GeometryJson)?> GetAsync(string geometryId, CancellationToken cancellationToken = default);
}
public interface IGeospatialArtifactStore
{
    Task<GeospatialArtifactReference?> GetAsync(string artifactId, CancellationToken cancellationToken = default);
}
public sealed record GeospatialIdempotencyClaim(string Scope, string Key, string RequestHash, DateTimeOffset ExpiresAt, int StatusCode, string? ResponseBody = null, string? ETag = null);

public sealed record GeospatialAnalysisRequest(
    string AlgorithmId,
    string AlgorithmVersion,
    string BoundaryGeoJson,
    DateTimeOffset? From,
    DateTimeOffset? To,
    string Domain,
    string? DomainObjectId,
    int? H3Resolution,
    IReadOnlyList<string> RequestedOutputs,
    IReadOnlyList<string> AssetIds,
    string? CorrelationId = null);

public sealed record GeospatialAnalysisAccepted(
    string WorkflowId,
    string ExecutionId,
    string Status,
    string AlgorithmId,
    string AlgorithmVersion,
    string CorrelationId);

public static class GeospatialAnalysisRequestValidation
{
    private static readonly HashSet<string> Domains = new(StringComparer.OrdinalIgnoreCase)
    {
        "agriculture", "forests", "water", "mining", "land", "urban", "infrastructure"
    };

    public static IReadOnlyList<string> Validate(GeospatialAnalysisRequest request)
    {
        var errors = new List<string>();
        if (string.IsNullOrWhiteSpace(request.AlgorithmId)) errors.Add("AlgorithmId is required.");
        if (string.IsNullOrWhiteSpace(request.AlgorithmVersion)) errors.Add("AlgorithmVersion is required.");
        if (string.IsNullOrWhiteSpace(request.BoundaryGeoJson)) errors.Add("BoundaryGeoJson is required.");
        if (string.IsNullOrWhiteSpace(request.Domain) || !Domains.Contains(request.Domain)) errors.Add("Domain is not supported.");
        if (request.From.HasValue && request.To.HasValue && request.From > request.To) errors.Add("From must be before To.");
        if (request.H3Resolution is < 0 or > 15) errors.Add("H3Resolution must be between 0 and 15.");
        if (request.RequestedOutputs is null || request.RequestedOutputs.Count == 0) errors.Add("At least one requested output is required.");
        return errors;
    }
}

public sealed class GeospatialConflictException(string message) : Exception(message);

public static class GeospatialHttpSemantics
{
    public static bool IsSafeToRetry(HttpMethod method) => method == HttpMethod.Get || method == HttpMethod.Head;
    public static bool IsServerFailure(HttpStatusCode status) => (int)status >= 500 || status is HttpStatusCode.RequestTimeout or (HttpStatusCode)429;
}
