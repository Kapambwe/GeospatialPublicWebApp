using System.Text.Json;
using GeospatialPublicWebApp.Models;

namespace GeospatialPublicWebApp.Contracts;

public static class GeospatialContractVersions
{
    public const string V1 = "geospatial.v1";
}

public sealed record GeoContractEnvelope<T>(
    T Data,
    string ContractVersion = GeospatialContractVersions.V1,
    string? CorrelationId = null,
    string? ETag = null,
    DateTimeOffset? GeneratedAt = null);

public sealed record GeoPage<T>(IReadOnlyList<T> Items, int Page, int PageSize, int Total, string? Next = null, string? Previous = null);

public sealed record GeoProblemDetails(
    string Type,
    string Title,
    int Status,
    string Detail,
    string Instance,
    string? CorrelationId = null,
    IReadOnlyDictionary<string, string[]>? Errors = null);

public sealed record GeoSourceReference(string Provider, string Collection, string ItemId, string AssetId, string? Checksum = null, string? License = null);

public sealed record GeoRasterObservation(
    string PublicId,
    GeoDomain Domain,
    string Indicator,
    DateTimeOffset ObservedAt,
    string AssetUrl,
    string MediaType,
    string Crs,
    int NativeResolutionMeters,
    decimal? NoDataValue,
    GeoSourceReference Source,
    GeospatialGovernanceMetadata Governance);

public sealed record GeoVectorObservation(
    string PublicId,
    GeoDomain Domain,
    string Indicator,
    DateTimeOffset ObservedAt,
    JsonElement Geometry,
    string GeometryType,
    string Crs,
    GeometryPrivacy GeometryPrivacy,
    GeoSourceReference Source,
    GeospatialGovernanceMetadata Governance);

public sealed record GeoH3Observation(
    string Cell,
    int Resolution,
    string? BoundaryGeoJson,
    string Indicator,
    decimal Value,
    string Unit,
    int ObservationCount,
    GeoSourceReference Source,
    GeospatialGovernanceMetadata Governance);

public sealed record GeoTimelineFrame(string FrameId, DateTimeOffset From, DateTimeOffset To, string AssetId, string Label, GeoSourceReference Source);
public sealed record GeoTimelineComparison(string ComparisonId, GeoTimelineFrame Before, GeoTimelineFrame After, string Method, IReadOnlyList<AnalysisMetric> Metrics, IReadOnlyList<AnalysisCaveat> Caveats, GeospatialGovernanceMetadata Governance);

public sealed record GeoFieldEvidence(string EvidenceId, GeoDomain Domain, string EvidenceType, DateTimeOffset CapturedAt, string? DeviceId, string? LocationGeoJson, IReadOnlyList<string> ArtefactUrls, GeospatialGovernanceMetadata Governance);
public sealed record GeoOperationalTask(string TaskId, GeoDomain Domain, string TaskType, string Status, string Priority, string? AssignedTo, DateTimeOffset? DueAt, string? SourceObservationId, GeospatialGovernanceMetadata Governance);
public sealed record GeoValidationResult(string ValidationId, string SubjectId, bool IsValid, IReadOnlyList<string> Errors, IReadOnlyList<string> Warnings, DateTimeOffset ValidatedAt, string ValidatorVersion);
public sealed record GeoPublicationRequest(string SubjectId, PublicationStatus Status, GeometryPrivacy GeometryPrivacy, int PublicationVersion, string? ApprovalReference, string? IdempotencyKey);

public sealed record GeoRequestOptions(
    string? CorrelationId = null,
    string? IfNoneMatch = null,
    string? IdempotencyKey = null,
    int MaxRetries = 3,
    CancellationToken CancellationToken = default);
