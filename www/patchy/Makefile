PORTNAME=	patchy
DISTVERSION=	0.1.4
CATEGORIES=	www devel
DISTNAME=	${PORTNAME}-${DISTVERSION}-port

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Code review, compatible with Phorge and Phabricator
WWW=		https://icy.skunkwerks.at/patchy

LICENSE=	BSD2CLAUSE
LICENSE_FILE=	${WRKSRC}/LICENSE

BUILD_DEPENDS=	${_ERLANG}/bin/erl:lang/erlang-runtime29 \
		cargo:lang/rust
RUN_DEPENDS=	${_ERLANG}/bin/erl:lang/erlang-runtime29 \
		patchy:devel/patchy-cli

USES=		gmake

USE_RC_SUBR=	patchy

MAKE_ENV=	CARGO_HOME=${WRKDIR}/.cargo \
		GMAKE=${GMAKE} \
		HOME=${WRKDIR} \
		PATH=${_ERLANG}/bin:${PATH}

ETCDIR=		${PREFIX}/etc/${PORTNAME}
SUB_FILES=	pkg-message
SUB_LIST=	ERLANG=${_ERLANG} \
		RELEASE=${_RELEASE}

WRKSRC=		${WRKDIR}/${PORTNAME}-${DISTVERSION}

PORTDOCS=	README.md

OPTIONS_DEFINE=	DOCS

_ERLANG=	${LOCALBASE}/lib/erlang29
_RELEASE=	${PREFIX}/libexec/${PORTNAME}

# The tarball is the release as `make tarball` packs it upstream: every
# application compiled, without the Erlang runtime and without the two
# NIF shared objects, which nifs/build.sh makes here.
do-build:
	(cd ${WRKSRC} && ${SETENV} ${MAKE_ENV} ${SH} nifs/build.sh)

do-install:
	${MKDIR} ${STAGEDIR}${_RELEASE}
.for dir in bin lib releases
	${CP} -a ${WRKSRC}/${dir} ${STAGEDIR}${_RELEASE}/
.endfor
	${FIND} ${STAGEDIR}${_RELEASE}/lib -type f -name '*.so' \
		-exec ${STRIP_CMD} {} \;
	${MKDIR} ${STAGEDIR}${ETCDIR}
	${INSTALL_DATA} ${WRKSRC}/freebsd/${PORTNAME}.env.sample \
		${STAGEDIR}${ETCDIR}/${PORTNAME}.env.sample
	${MKDIR} ${STAGEDIR}/var/db/${PORTNAME}

do-install-DOCS-on:
	${MKDIR} ${STAGEDIR}${DOCSDIR}
	${INSTALL_DATA} ${WRKSRC}/README.md ${STAGEDIR}${DOCSDIR}/

# the release's files, with their application versions, go in the plist
# here rather than by hand
post-install:
	@cd ${STAGEDIR}${PREFIX} && \
		${FIND} libexec/${PORTNAME} -type f -o -type l | \
		${SORT} >> ${TMPPLIST}

# The tarball is not published. It is the release as patchy's
# make tarball packs it, kept in the distfiles cache, where a build finds
# it as if it had been fetched.
#
#   make _tarball	clone the tag of DISTVERSION, build and pack the
#			release there with its make tarball, put it in the
#			cache and run makesum. It needs the network, and
#			the Fluxon Hex repository that patchy's make prepare
#			sets up.
#   make _upload	copy it to the cache of the other build host
_PATCHY_GIT?=	https://git.skunkwerks.at/patchy.git
_PATCHY_TREE=	${WRKDIR}/patchy
_UPLOAD?=	${USER}@a05:/var/cache/distfiles/

_tarball:
	${RM} -r ${_PATCHY_TREE}
	@${MKDIR} ${WRKDIR}
	git clone --quiet --branch ${DISTVERSION} ${_PATCHY_GIT} ${_PATCHY_TREE}
	${MAKE} -C ${_PATCHY_TREE} tarball
	${INSTALL_DATA} ${_PATCHY_TREE}/_build/prod/${DISTNAME}${EXTRACT_SUFX} \
		${DISTDIR}/
	cd ${.CURDIR} && ${MAKE} makesum

_upload:
	rsync -Phrivald --inplace --chmod=F644 \
		${DISTDIR}/${DISTNAME}${EXTRACT_SUFX} ${_UPLOAD}

.include <bsd.port.mk>
