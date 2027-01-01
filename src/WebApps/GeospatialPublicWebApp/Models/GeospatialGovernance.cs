namespace GeospatialPublicWebApp.Models;

/// <summary>Evidence class shown to the public. These values must not be confused with legal decisions.</summary>
public enum GeoEvidenceClass { Observation, Estimate, Exposure, VerifiedImpact, Task, LegalDecision }

/// <summary>Lifecycle of a scientific observation or derived analysis.</summary>
public enum GeoObservationStatus { Observed, Estimated, Provisional, UnderReview, Verified, Rejected, Corrected, Superseded, Stale, Reprocessing, Withdrawn }

/// <summary>Versioned provenance for a public geospatial projection.</summary>
public sealed record GeospatialGovernanceMetadata(
    string ObservationId,
    int PublicationVersion,
    string SourceVersion,
    string AlgorithmVersion,
    string BoundaryVersion,
    GeoEvidenceClass EvidenceClass,
    GeoObservationStatus ObservationStatus,
    string? PublicExplanation,
    string? Caveat,
    decimal? Confidence,
    string? Uncertainty,
    DateTimeOffset? StaleAfter,
    string? CorrectionOf = null,
    string? Supersedes = null,
    string? ReprocessingRunId = null,
    string? AuditReference = null);

public sealed record PublicGeometryDecision(bool Allowed, GeometryPrivacy EffectivePrivacy, string? Reason);

public static class GeospatialGovernanceRules
{
    public static bool IsPubliclyPublishable(PublicationStatus status, GeospatialGovernanceMetadata? metadata, DateTimeOffset now)
    {
        if (status is not (PublicationStatus.Published or PublicationStatus.Active)) return false;
        if (metadata is null) return true; // legacy records remain compatible; new records should always provide metadata.
        if (metadata.ObservationStatus is GeoObservationStatus.Withdrawn or GeoObservationStatus.Rejected or GeoObservationStatus.Superseded or GeoObservationStatus.Stale or GeoObservationStatus.Reprocessing) return false;
        return !metadata.StaleAfter.HasValue || metadata.StaleAfter.Value > now;
    }

    public static PublicGeometryDecision DecideGeometry(GeometryPrivacy privacy, bool explicitlyApprovedExact = false)
    {
        if (privacy == GeometryPrivacy.Hidden) return new(false, GeometryPrivacy.Hidden, "Geometry is withheld by the privacy policy.");
        if (privacy == GeometryPrivacy.Exact && !explicitlyApprovedExact) return new(true, GeometryPrivacy.Generalized, "Exact geometry requires explicit public-release approval.");
        return new(true, privacy, null);
    }
}
