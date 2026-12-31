PORTNAME=	talaria
DISTVERSIONPREFIX=	v
DISTVERSION=	0.1.8
CATEGORIES=	misc

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Native terminal UI for the Hermes AI agent
WWW=		https://github.com/inaki/talaria

LICENSE=	MIT
LICENSE_FILE=	${WRKSRC}/LICENSE

RUN_DEPENDS=	hermes:misc/hermes-agent

USES=		cargo
USE_GITHUB=	yes
GH_ACCOUNT=	inaki

CARGO_FEATURES=	--no-default-features

MAKE_ENV=	TALARIA_GATEWAY_ENV="${GATEWAY_ENV}"

# Temporary: replace with PATCHFILES from skunkwerks/talaria once pushed.
EXTRA_PATCHES=	${PATCHDIR}/extra-patch-gateway-env:-p1 \
		${PATCHDIR}/extra-patch-update-check:-p1

PLIST_FILES=	bin/talaria

# talaria runs hermes' python directly, not the bin/hermes wrapper, so pass
# on the data paths that misc/hermes-agent's wrapper would set.
GATEWAY_ENV=	HERMES_BUNDLED_SKILLS=${HERMES_DATADIR}/skills \
		HERMES_OPTIONAL_SKILLS=${HERMES_DATADIR}/optional-skills
HERMES_DATADIR=	${LOCALBASE}/share/hermes-agent

.include <bsd.port.mk>
