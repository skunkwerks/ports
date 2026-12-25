PORTNAME=	rolldown
DISTVERSIONPREFIX=	v
DISTVERSION=	1.5.0
CATEGORIES=	www devel

MAINTAINER=	dch@FreeBSD.org
COMMENT=	Native module of the rolldown JavaScript bundler, used by vite
WWW=		https://rolldown.rs/ \
		https://github.com/rolldown/rolldown

LICENSE=	MIT
LICENSE_FILE=	${WRKSRC}/LICENSE

ONLY_FOR_ARCHS=	aarch64 amd64
ONLY_FOR_ARCHS_REASON=	not tested on other architectures

TEST_DEPENDS=	node:www/node${NODEJS_VERSION}

USES=		cargo cmake:indirect nodejs:env
USE_GITHUB=	yes

CARGO_BUILD_ARGS=	--package rolldown_binding
CARGO_INSTALL=		no
CARGO_TEST=		no

SUB_FILES=	package.json
SUB_LIST=	BINDING=${_BINDING} \
		DISTVERSION=${DISTVERSION} \
		NODE_ARCH=${_NODE_ARCH}

PLIST_FILES=	${_BINDING_DIR}/${_BINDING} \
		${_BINDING_DIR}/LICENSE \
		${_BINDING_DIR}/package.json

_NODE_ARCH=	${ARCH:S/aarch64/arm64/:S/amd64/x64/}
# what rolldown's binding.cjs loads from @rolldown/binding-freebsd-<arch>
_BINDING=	rolldown-binding.freebsd-${_NODE_ARCH}.node
_BINDING_DIR=	lib/node_modules/@rolldown/binding-freebsd-${_NODE_ARCH}

do-install:
	${MKDIR} ${STAGEDIR}${PREFIX}/${_BINDING_DIR}
	${INSTALL_LIB} ${CARGO_TARGET_DIR}/release/librolldown_binding.so \
		${STAGEDIR}${PREFIX}/${_BINDING_DIR}/${_BINDING}
	${INSTALL_DATA} ${WRKDIR}/package.json ${WRKSRC}/LICENSE \
		${STAGEDIR}${PREFIX}/${_BINDING_DIR}

# load the module and use it to transform and minify a TypeScript snippet
do-test:
	${LOCALBASE}/bin/node -e ' \
		const b = require("${STAGEDIR}${PREFIX}/${_BINDING_DIR}"); \
		const t = b.transformSync("a.ts", "const n: number = 40 + 2; export { n };"); \
		if (t.errors.length || !t.code.includes("40 + 2")) throw t; \
		const m = b.minifySync("a.js", t.code); \
		if (m.errors.length || m.code.includes(" : ")) throw m; \
		console.log(m.code);'

.include <bsd.port.mk>
