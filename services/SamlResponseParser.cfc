component {

// CONSTRUCTOR
	/**
	 * @httpPostResponseBindingParser.inject     httpPostResponseBindingParser
	 * @httpRedirectResponseBindingParser.inject httpRedirectResponseBindingParser
	 * @samlEntityPool.inject                    samlEntityPool
	 * @openSamlUtils.inject                     openSamlUtils
	 * @samlResponseSecurityService.inject       samlResponseSecurityService
	 *
	 */
	public any function init(
		  required any httpPostResponseBindingParser
		, required any httpRedirectResponseBindingParser
		, required any samlEntityPool
		, required any openSamlUtils
		, required any samlResponseSecurityService
	) {
		_setHttpPostResponseBindingParser( arguments.httpPostResponseBindingParser );
		_setHttpRedirectResponseBindingParser( arguments.httpRedirectResponseBindingParser );
		_setSamlEntityPool( arguments.samlEntityPool );
		_setOpenSamlUtils( arguments.openSamlUtils );
		_setSamlResponseSecurityService( arguments.samlResponseSecurityService );

		return this;
	}

// PUBLIC API METHODS
	public struct function parse( string issuerType="idp" ) {
		var parsedResponse = ( _isPostRequest() ? _getHttpPostResponseBindingParser() : _getHttpRedirectResponseBindinParser() ).parse();

		parsedResponse.samlResponse = parsedResponse.samlResponse.getMemento()

		if ( Len( Trim( parsedResponse.samlResponse.issuer ?: "" ) ) ) {
			try {
				parsedResponse.issuerEntity = _getSamlEntityPool().getEntity(
					  entityId   = parsedResponse.samlResponse.issuer
					, entityType = arguments.issuerType
					, audience   = parsedResponse.samlResponse.audience
				);

				if ( arguments.issuerType == "idp" ) {
					if ( !IsBoolean( parsedResponse.issuerEntity.idpRecord.enabled ?: "" ) || ! parsedResponse.issuerEntity.idpRecord.enabled ) {
						throw( type="entitypool.missingidentity" );
					}
				} else {

				}

				var nowish = DateConvert( "local2Utc", Now() );
				if ( nowish > parsedResponse.samlResponse.notAfter || nowish < parsedResponse.samlResponse.notBefore ) {
					throw( type="saml2responseparser.assertion.timed.out", message="This login request has timed out. Please try again." );
				}

				if ( arguments.issuerType == "idp" ) {
					_validateConsumerResponse( parsedResponse );
				}
			} catch ( "entitypool.missingentity" e ) {
				parsedResponse.issuerEntity = {};
			}

		} else {
			parsedResponse.issuerEntity = {};
		}

		return parsedResponse;
	}

// PRIVATE HELPERS
	private void function _validateConsumerResponse( required struct parsedResponse ) {
		var sigValid = _getOpenSamlUtils().validateSignatures(
			  samlResponse = arguments.parsedResponse.samlXml
			, idpMeta      = arguments.parsedResponse.issuerEntity.idpRecord.metadata ?: ""
		);

		if ( !sigValid ) {
			throw(
				  type    = "saml2responseparser.invalid.signature"
				, message = "The assertion response failed signature validation."
				, detail  = arguments.parsedResponse.samlXml
			);
		}

		var inResponseTo = arguments.parsedResponse.samlResponse.inResponseTo ?: "";
		if ( Len( Trim( inResponseTo ) ) && !_getSamlResponseSecurityService().consumeAuthnRequestId( inResponseTo ) ) {
			arguments.parsedResponse.error = "invalidinresponseto";
			return;
		}

		var assertionId = arguments.parsedResponse.samlResponse.assertionId ?: "";
		if ( !_getSamlResponseSecurityService().registerAssertion(
			  assertionId  = assertionId
			, notOnOrAfter = arguments.parsedResponse.samlResponse.notAfter ?: ""
		) ) {
			arguments.parsedResponse.error = Len( Trim( assertionId ) ) ? "assertionreplay" : "missingassertionid";
		}
	}

	private boolean function _isPostRequest() {
		var req = getHTTPRequestData( false );

		return ( req.method ?: "GET" ) == "POST";
	}

// GETTERS AND SETTERS
	private any function _getHttpPostResponseBindingParser() {
		return _httpPostResponseBindingParser;
	}
	private void function _setHttpPostResponseBindingParser( required any httpPostResponseBindingParser ) {
		_httpPostResponseBindingParser = arguments.httpPostResponseBindingParser;
	}

	private any function _getHttpRedirectResponseBindinParser() {
		return _HttpRedirectResponseBindinParser;
	}
	private void function _setHttpRedirectResponseBindingParser( required any HttpRedirectResponseBindinParser ) {
		_HttpRedirectResponseBindinParser = arguments.HttpRedirectResponseBindinParser;
	}

	private any function _getSamlEntityPool() {
		return _samlEntityPool;
	}
	private void function _setSamlEntityPool( required any samlEntityPool ) {
		_samlEntityPool = arguments.samlEntityPool;
	}

	private any function _getOpenSamlUtils() {
		return _openSamlUtils;
	}
	private void function _setOpenSamlUtils( required any openSamlUtils ) {
		_openSamlUtils = arguments.openSamlUtils;
	}

	private any function _getSamlResponseSecurityService() {
		return _samlResponseSecurityService;
	}
	private void function _setSamlResponseSecurityService( required any samlResponseSecurityService ) {
		_samlResponseSecurityService = arguments.samlResponseSecurityService;
	}

}
