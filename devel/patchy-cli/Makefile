PORTNAME=	patchy-cli
DISTVERSION=	0.1.4
CATEGORIES=	devel
MASTER_SITES=	https://raw.githubusercontent.com/freebsd/freebsd-src/${_GITARC_REV}/tools/tools/git/:gitarc
DISTFILES=	${DISTNAME}${EXTRACT_SUFX} \
		git-arc.1:gitarc \
		git-arc.sh:gitarc
DIST_SUBDIR=	${PORTNAME}_${_GITARC_REV}
EXTRACT_ONLY=	${DISTNAME}${EXTRACT_SUFX}

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Code review client for patchy and Phorge, with git arc
WWW=		https://icy.skunkwerks.at/patchy

LICENSE=	BSD2CLAUSE
LICENSE_FILE=	${WRKSRC}/LICENSE

RUN_DEPENDS=	git:devel/git \
		jq:textproc/jq

USES=		go:modules

GO_TARGET=	.:patchy
GO_BUILDFLAGS=	-ldflags "-X main.version=${DISTVERSION}"

CONFLICTS_INSTALL=	freebsd-git-arc

PLIST_FILES=	${_COMMANDS:S,^,share/man/man1/patchy-,:S,$,.1.gz,} \
		bin/git-arc \
		bin/git-patchy \
		bin/patchy \
		share/man/man1/git-arc.1.gz \
		share/man/man1/git-patchy.1.gz \
		share/man/man1/patchy.1.gz

# the freebsd-src commit that git-arc comes from, as in devel/freebsd-git-arc
_GITARC_REV=	4aeab132f6d8f38f5434315db22dbeb3072e5d2c
# the commands that have a manual page of their own
_COMMANDS=	call-conduit close-revision diff export land list patch uri

post-extract:
	${CP} ${DISTDIR}/${DIST_SUBDIR}/git-arc.1 \
		${DISTDIR}/${DIST_SUBDIR}/git-arc.sh ${WRKSRC}/

post-build:
	${GO_WRKDIR_BIN}/patchy -man > ${WRKSRC}/patchy.1
.for command in ${_COMMANDS}
	${GO_WRKDIR_BIN}/patchy ${command} -man > ${WRKSRC}/patchy-${command}.1
.endfor

post-install:
	${INSTALL_SCRIPT} ${WRKSRC}/git-arc.sh ${STAGEDIR}${PREFIX}/bin/git-arc
	${RLN} ${STAGEDIR}${PREFIX}/bin/git-arc \
		${STAGEDIR}${PREFIX}/bin/git-patchy
	${INSTALL_MAN} ${WRKSRC}/git-arc.1 ${WRKSRC}/patchy.1 \
		${_COMMANDS:S,^,${WRKSRC}/patchy-,:S,$,.1,} \
		${STAGEDIR}${PREFIX}/share/man/man1/
	${RLN} ${STAGEDIR}${PREFIX}/share/man/man1/git-arc.1 \
		${STAGEDIR}${PREFIX}/share/man/man1/git-patchy.1

# The patchy tarball is not published. It is packed from the client's
# cli/v<version> tag in patchy's repository and kept in the distfiles
# cache, where a build finds it as if it had been fetched.
#
#   make _tarball	clean, clone the cli/v tag of DISTVERSION, pack the
#			client there with its make cli-tarball, put it in
#			the cache and run makesum
#   make _upload	copy it to the cache of the other build host
#
# The work directory goes first: its cookies carry no version, and an
# older build left in it would be packaged as the new one.
_PATCHY_GIT?=	https://git.skunkwerks.at/patchy.git
_PATCHY_TREE=	${WRKDIR}/patchy
_UPLOAD?=	${USER}@a05:/var/cache/distfiles/

_tarball:
	cd ${.CURDIR} && ${MAKE} clean
	@${MKDIR} ${WRKDIR} ${DISTDIR}/${DIST_SUBDIR}
	git clone --quiet --branch cli/v${DISTVERSION} ${_PATCHY_GIT} \
		${_PATCHY_TREE}
	${MAKE} -C ${_PATCHY_TREE} cli-tarball
	${INSTALL_DATA} ${_PATCHY_TREE}/_build/${DISTNAME}${EXTRACT_SUFX} \
		${DISTDIR}/${DIST_SUBDIR}/
	cd ${.CURDIR} && ${MAKE} makesum

_upload:
	rsync -Phrivald --inplace --chmod=F644 \
		${DISTDIR}/${DIST_SUBDIR}/${DISTNAME}${EXTRACT_SUFX} \
		${_UPLOAD}${DIST_SUBDIR}/

.include <bsd.port.mk>
