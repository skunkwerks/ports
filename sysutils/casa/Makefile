PORTNAME=	casa
DISTVERSION=	0.0.61
CATEGORIES=	sysutils
MASTER_SITES=	LOCAL/dch/
DISTFILES=	casa/${DISTNAME}${EXTRACT_SUFX}

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Configuration management daemon with Lua policy and a raft cluster
WWW=		https://github.com/dch/casa

LICENSE=	APACHE20 BSD2CLAUSE BSD3CLAUSE ISCL MIT UNICODE3
LICENSE_COMB=	multi
LICENSE_NAME_UNICODE3=	Unicode License v3
LICENSE_FILE=	${WRKSRC}/LICENSE.md
LICENSE_PERMS_UNICODE3=	dist-mirror dist-sell pkg-mirror pkg-sell auto-accept

USES=		cargo cmake:indirect tar:xz
USE_RC_SUBR=	casa

CARGO_INSTALL_PATH=	casa
# The bundled libucl asks for CMake 2.8, which CMake 4 refuses.
CARGO_ENV=		CMAKE_POLICY_VERSION_MINIMUM=3.5
# Frame pointers let DTrace's ustack() walk casa's frames. The symbols
# and line tables stay in, from [profile.release] in Cargo.toml.
RUSTFLAGS+=		-C force-frame-pointers=yes

# sysutils/casa-c-agent installs the C agent as casa in its place.
CONFLICTS_INSTALL=	casa-c-agent

SUB_FILES=	pkg-message

# The official plugins. dns, env, file, http, openbao and secret are the
# fetchers.
_PLUGINS=	dns env file haproxy http monitor openbao podman secret
_PLUGIN_FILES=	${_PLUGINS:S,$,/init.lua,} ${_PLUGINS:S,$,/plugin.ucl,} \
		haproxy/socket.lua podman/api.lua

PLIST_FILES=	"@dir(root,wheel,0700) /var/db/casa" \
		${_PLUGIN_FILES:S,^,share/casa/plugins/,} \
		"@sample ${ETCDIR}/casa.ucl.sample" \
		bin/casa \
		etc/newsyslog.conf.d/casa.conf \
		etc/syslog.d/casa.conf \
		share/examples/casa/rctl.json \
		share/examples/casa/rctl.sh \
		share/man/man1/casa.1.gz
PORTDOCS=	CHANGELOG.md LICENSE.md OPERATIONS.md PATTERNS.md README.md \
		USAGE.md
PORTEXAMPLES=	Makefile backend check-failover.sh check.sh failover fetch \
		front hello image openbao seeded site

OPTIONS_DEFINE=	DOCS EXAMPLES

# config generate lists the settings of the official plugins it finds
# beside the binary, so the plugins are linked there first. The sample's
# dir line then names the build tree, and is set to where they install.
post-build:
	${CARGO_TARGET_DIR}/release/casa --manpage > ${WRKDIR}/casa.1
	${LN} -sfh ${WRKSRC}/casa-plugins ${CARGO_TARGET_DIR}/release/plugins
	${CARGO_TARGET_DIR}/release/casa config generate | \
		${SED} -e 's|^\(  # dir = "\)[^"]*"|\1${PREFIX}/share/casa/plugins"|' \
		> ${WRKDIR}/casa.ucl.sample
	${RM} ${CARGO_TARGET_DIR}/release/plugins

post-install:
	@${MKDIR} ${STAGEDIR}${ETCDIR} \
		${STAGEDIR}${PREFIX}/etc/newsyslog.conf.d \
		${STAGEDIR}${PREFIX}/etc/syslog.d \
		${_PLUGINS:S,^,${STAGEDIR}${PREFIX}/share/casa/plugins/,} \
		${STAGEDIR}${PREFIX}/share/examples/casa \
		${STAGEDIR}/var/db/casa
.for f in ${_PLUGIN_FILES}
	${INSTALL_DATA} ${WRKSRC}/casa-plugins/${f} \
		${STAGEDIR}${PREFIX}/share/casa/plugins/${f}
.endfor
	${INSTALL_DATA} ${WRKSRC}/contrib/freebsd/${PKGORIGIN}/files/rctl.json \
		${STAGEDIR}${PREFIX}/share/examples/casa/rctl.json
	${INSTALL_SCRIPT} ${WRKSRC}/contrib/freebsd/${PKGORIGIN}/files/rctl.sh \
		${STAGEDIR}${PREFIX}/share/examples/casa/rctl.sh
	${INSTALL_DATA} ${WRKDIR}/casa.ucl.sample ${STAGEDIR}${ETCDIR}
	${INSTALL_DATA} ${WRKSRC}/contrib/freebsd/${PKGORIGIN}/files/newsyslog-casa.conf \
		${STAGEDIR}${PREFIX}/etc/newsyslog.conf.d/casa.conf
	${INSTALL_DATA} ${WRKSRC}/contrib/freebsd/${PKGORIGIN}/files/casa.syslog.conf \
		${STAGEDIR}${PREFIX}/etc/syslog.d/casa.conf
	${INSTALL_MAN} ${WRKDIR}/casa.1 ${STAGEDIR}${PREFIX}/share/man/man1

post-install-DOCS-on:
	@${MKDIR} ${STAGEDIR}${DOCSDIR}
	${INSTALL_DATA} ${PORTDOCS:S,^,${WRKSRC}/,} ${STAGEDIR}${DOCSDIR}

# The policies that USAGE.md and PATTERNS.md show, with the guide's
# Makefile. They go beside rctl.json and rctl.sh, which are always
# installed.
post-install-EXAMPLES-on:
	(cd ${WRKSRC}/examples && ${COPYTREE_SHARE} . ${STAGEDIR}${EXAMPLESDIR})
	${INSTALL_SCRIPT} ${WRKSRC}/examples/check.sh ${STAGEDIR}${EXAMPLESDIR}

# A maintainer target, run from the port's place in the casa tree:
#
#   make _tarball	the source archive of the tag DISTVERSION, from
#			git archive of this tree, then makesum. The
#			repository is private, so no site serves the
#			archive. It stays in this host's distfiles
#			cache, where poudriere reads it.
_CASA_TREE?=	${.CURDIR}/../../../..

_tarball:
	${MKDIR} ${_DISTDIR}/casa
	git -C ${_CASA_TREE} archive --format=tar --prefix=${DISTNAME}/ \
		${DISTVERSIONFULL} | ${XZ_CMD} > ${_DISTDIR}/casa/${DISTNAME}${EXTRACT_SUFX}
	${CHMOD} 644 ${_DISTDIR}/casa/${DISTNAME}${EXTRACT_SUFX}
	cd ${.CURDIR} && ${MAKE} makesum

.include <bsd.port.mk>
