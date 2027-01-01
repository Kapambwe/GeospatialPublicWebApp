using GeospatialPublicWebApp.Models;

namespace GeospatialPublicWebApp.Services;

public interface IPublicPublicationPolicy
{
    bool CanPublish(PublicationStatus status);
    bool CanExposeGeometry(GeometryPrivacy privacy);
    bool IsPublic<T>(PublicGeoFeature<T> feature);
    PublicGeometryDecision GetGeometryDecision(GeometryPrivacy privacy, bool explicitlyApprovedExact = false);
}

public sealed class PublicPublicationPolicy : IPublicPublicationPolicy
{
    public bool CanPublish(PublicationStatus status) => status is PublicationStatus.Published or PublicationStatus.Active;
    public bool CanExposeGeometry(GeometryPrivacy privacy) => GeospatialGovernanceRules.DecideGeometry(privacy).Allowed;
    public PublicGeometryDecision GetGeometryDecision(GeometryPrivacy privacy, bool explicitlyApprovedExact = false) => GeospatialGovernanceRules.DecideGeometry(privacy, explicitlyApprovedExact);
    public bool IsPublic<T>(PublicGeoFeature<T> feature) =>
        GeospatialGovernanceRules.IsPubliclyPublishable(feature.Status, feature.Governance, DateTimeOffset.UtcNow) &&
        GetGeometryDecision(feature.GeometryPrivacy).Allowed;
}
