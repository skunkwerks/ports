PORTNAME=	hermes-webapp
PORTVERSION=	${HERMES_VERSION}
CATEGORIES=	www
MASTER_SITES=	LOCAL/dch

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Browser workspace for the Hermes AI agent
WWW=		https://github.com/NousResearch/hermes-agent

LICENSE=	MIT

# The Webapp talks to hermes-agent's gateway, whose protocol moves with
# each release: pin to the same version.
RUN_DEPENDS=	hermes-agent>=${PORTVERSION}<${PORTVERSION}_99:misc/hermes-agent

NO_ARCH=	yes
NO_BUILD=	yes

# The gateway's Webapp listener serves apps/desktop/dist-webapp under the
# hermes-agent install tree, as soon as index.html is there.  Without one
# `hermes webapp` tries a pnpm build inside the read-only install tree.
HERMES_WEBAPPDIR=	${PREFIX}/lib/hermes-agent/apps/desktop/dist-webapp

# Upstream ships no prebuilt Webapp.  The distfile is the Vite bundle of
# apps/desktop for the browser: static HTML, CSS and JS with hashed asset
# names, so NO_ARCH-safe.  Regenerate it on every bump from the
# hermes-agent source tarball (amd64, node 24+; the repo is a pnpm
# workspace, pnpm version pinned in pm/lock.json):
#
#   tar xzf ${DISTDIR}/NousResearch-hermes-agent-${PORTVERSION}-v${PORTVERSION}_GH0.tar.gz
#   cd hermes-agent-${PORTVERSION}
#   npm install --prefix /tmp/pnpm12 pnpm@12.15.0
#   export PATH=/tmp/pnpm12/node_modules/.bin:$PATH
#   pnpm_config_engine_strict=false \
#       node apps/desktop/scripts/build-webapp.mjs
#   cp -a apps/desktop/dist-webapp /tmp/${DISTNAME}
#   cd /tmp && tar --no-acls --no-xattrs --no-fflags --uid=0 --gid=0 \
#       -czf ${DISTNAME}${EXTRACT_SUFX} ${DISTNAME}
#
# then upload to LOCAL/<committer> and make makesum.  The build installs
# its node modules into .build/webapp-workspace, with scripts off and no
# Electron download.

do-install:
	${MKDIR} ${STAGEDIR}${HERMES_WEBAPPDIR}
	cd ${WRKSRC} && ${COPYTREE_SHARE} . ${STAGEDIR}${HERMES_WEBAPPDIR}

# 600 files with hashed names, so the list is made from the staged tree
post-stage:
	@(cd ${STAGEDIR}${PREFIX} && \
		${FIND} ${HERMES_WEBAPPDIR:S,^${PREFIX}/,,} -type f) \
		| ${SORT} >> ${TMPPLIST}

.include "${.CURDIR}/../../misc/hermes-agent/Makefile.version"
.include <bsd.port.mk>
