PORTNAME=	ipmaze
DISTVERSION=	3.13.0
CATEGORIES=	net-mgmt www python
DIST_SUBDIR=	${PORTNAME}

MAINTAINER=	dch@FreeBSD.org
COMMENT=	IP address management for homelabs and small networks
WWW=		https://github.com/amaze-labs/IPMaze

LICENSE=	AGPLv3+ APACHE20 BSD2CLAUSE BSD3CLAUSE ISC MIT OFL11
LICENSE_COMB=	multi
LICENSE_FILE_AGPLv3+ =	${WRKSRC}/LICENSE

ONLY_FOR_ARCHS=	amd64
ONLY_FOR_ARCHS_REASON=	vite, tailwindcss and lightningcss publish native FreeBSD modules for amd64 only

RUN_DEPENDS=	${PYTHON_PKGNAMEPREFIX}alembic>=1.13:databases/py-alembic@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}argon2-cffi>=0:security/py-argon2-cffi@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}cryptography>=0:security/py-cryptography@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}email-validator>=2:mail/py-email-validator@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}fastapi>=0.115:www/py-fastapi@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}httpx>=0:www/py-httpx@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}idna>=0:dns/py-idna@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}joserfc>=1.6.8:security/py-joserfc@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}passlib>=1.7.4:security/py-passlib@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}prometheus-client>=0.21:net-mgmt/py-prometheus-client@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}pyjwt>=2.13.0:www/py-pyjwt@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}pyotp>=2.9:security/py-pyotp@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}python-dotenv>=1.0:www/py-python-dotenv@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}sqlite3>=0:databases/py-sqlite3@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}sqlmodel>=0.0.24:databases/py-sqlmodel@${PY_FLAVOR} \
		${PYTHON_PKGNAMEPREFIX}uvicorn>=0:www/py-uvicorn@${PY_FLAVOR}

USES=		nodejs:26,build npm:npm,build python:3.11+
USE_GITHUB=	yes
GH_ACCOUNT=	amaze-labs
GH_PROJECT=	IPMaze
USE_RC_SUBR=	${PORTNAME}

NO_ARCH=	yes

SUB_FILES=	pkg-message
SUB_LIST=	DISTVERSION=${DISTVERSION} \
		PYTHON_CMD=${PYTHON_CMD}

USERS=		${PORTNAME}
GROUPS=		${PORTNAME}

PLIST_FILES=	"@dir(${USERS},${GROUPS},0750) /var/db/${PORTNAME}" \
		"@sample ${ETCDIR}/${PORTNAME}.env.sample"

OPTIONS_DEFINE=		PGSQL
OPTIONS_DEFAULT=	PGSQL

PGSQL_DESC=		PostgreSQL database support, with DATABASE_URL
PGSQL_RUN_DEPENDS=	${PYTHON_PKGNAMEPREFIX}psycopg>=3.1:databases/py-psycopg@${PY_FLAVOR}

NPM_EXTRACT_WRKSRC=	${WRKSRC}/frontend
# npm installs optional native modules only for the target os and cpu
NPM_FETCH_FLAGS+=	--os=freebsd --cpu=${NPM_NODEJS_ARCH}

# the backend's sources, without its tests and the files of its dev tools
_BACKEND_EXCLUDE=	.env.example CLAUDE.md pyproject.toml tests uv.lock

do-build:
	cd ${NPM_EXTRACT_WRKSRC} && ${SETENVI} ${WRK_ENV} ${MAKE_ENV} \
		npm_config_offline=true npm_config_update_notifier=false \
		${NPM_CMDNAME} run build

do-install:
	${MKDIR} ${STAGEDIR}${DATADIR}/backend ${STAGEDIR}${ETCDIR} \
		${STAGEDIR}/var/db/${PORTNAME}
	cd ${WRKSRC}/backend && ${COPYTREE_SHARE} . ${STAGEDIR}${DATADIR}/backend
	cd ${STAGEDIR}${DATADIR}/backend && ${RM} -r ${_BACKEND_EXCLUDE}
	${MKDIR} ${STAGEDIR}${DATADIR}/static
	cd ${NPM_EXTRACT_WRKSRC}/dist && \
		${COPYTREE_SHARE} . ${STAGEDIR}${DATADIR}/static
	${INSTALL_DATA} ${WRKSRC}/THIRD-PARTY-NOTICES.md ${STAGEDIR}${DATADIR}
	${INSTALL_DATA} ${WRKSRC}/.env.example \
		${STAGEDIR}${ETCDIR}/${PORTNAME}.env.sample
	${PYTHON_CMD} -m compileall -q -d ${DATADIR}/backend \
		${STAGEDIR}${DATADIR}/backend

# hashed asset names and bytecode change with every version, so the
# installed tree goes in the plist here rather than by hand
post-install:
	@cd ${STAGEDIR}${PREFIX} && \
		${FIND} share/${PORTNAME} -type f | ${SORT} >> ${TMPPLIST}

.include <bsd.port.mk>
