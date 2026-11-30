component extends="testbox.system.BaseSpec" {

	function run() {
		describe( "_validateConsumerResponse()", function(){
			it( "should set invalidsignature when signature validation fails", function(){
				var openSamlUtils = getMockBox().createStub();
				openSamlUtils.$( "validateSignatures", false );

				var securityService = getMockBox().createStub();
				var parser          = _getParser( openSamlUtils=openSamlUtils, securityService=securityService );
				var parsedResponse  = _getParsedResponse();

				parser._validateConsumerResponse( parsedResponse );

				expect( parsedResponse.error ?: "" ).toBe( "invalidsignature" );
				expect( securityService.$once( "consumeAuthnRequestId" ) ).toBeFalse();
			} );

			it( "should set invalidinresponseto when InResponseTo cannot be consumed", function(){
				var openSamlUtils = getMockBox().createStub();
				openSamlUtils.$( "validateSignatures", true );

				var securityService = getMockBox().createStub();
				securityService.$( "consumeAuthnRequestId", false );

				var parser         = _getParser( openSamlUtils=openSamlUtils, securityService=securityService );
				var parsedResponse = _getParsedResponse( inResponseTo="apendingrequest" );

				parser._validateConsumerResponse( parsedResponse );

				expect( parsedResponse.error ?: "" ).toBe( "invalidinresponseto" );
			} );

			it( "should set assertionreplay when the assertion id was already used", function(){
				var openSamlUtils = getMockBox().createStub();
				openSamlUtils.$( "validateSignatures", true );

				var securityService = getMockBox().createStub();
				securityService.$( "consumeAuthnRequestId", true );
				securityService.$( "registerAssertion", false );

				var parser         = _getParser( openSamlUtils=openSamlUtils, securityService=securityService );
				var parsedResponse = _getParsedResponse( inResponseTo="apendingrequest", assertionId="aassertion1" );

				parser._validateConsumerResponse( parsedResponse );

				expect( parsedResponse.error ?: "" ).toBe( "assertionreplay" );
			} );

			it( "should set missingassertionid when assertion id is blank and registration fails", function(){
				var openSamlUtils = getMockBox().createStub();
				openSamlUtils.$( "validateSignatures", true );

				var securityService = getMockBox().createStub();
				securityService.$( "registerAssertion", false );

				var parser         = _getParser( openSamlUtils=openSamlUtils, securityService=securityService );
				var parsedResponse = _getParsedResponse( inResponseTo="", assertionId="" );

				parser._validateConsumerResponse( parsedResponse );

				expect( parsedResponse.error ?: "" ).toBe( "missingassertionid" );
			} );

			it( "should allow IdP-initiated responses with an empty InResponseTo when signature and assertion checks pass", function(){
				var openSamlUtils = getMockBox().createStub();
				openSamlUtils.$( "validateSignatures", true );

				var securityService = getMockBox().createStub();
				securityService.$( "registerAssertion", true );

				var parser         = _getParser( openSamlUtils=openSamlUtils, securityService=securityService );
				var parsedResponse = _getParsedResponse( inResponseTo="", assertionId="aassertion1" );

				parser._validateConsumerResponse( parsedResponse );

				expect( parsedResponse ).notToHaveKey( "error" );
				expect( securityService.$once( "consumeAuthnRequestId" ) ).toBeFalse();
				expect( securityService.$once( "registerAssertion" ) ).toBeTrue();
			} );

			it( "should pass when signature, InResponseTo and assertion registration all succeed", function(){
				var openSamlUtils = getMockBox().createStub();
				openSamlUtils.$( "validateSignatures", true );

				var securityService = getMockBox().createStub();
				securityService.$( "consumeAuthnRequestId", true );
				securityService.$( "registerAssertion", true );

				var parser         = _getParser( openSamlUtils=openSamlUtils, securityService=securityService );
				var parsedResponse = _getParsedResponse( inResponseTo="apendingrequest", assertionId="aassertion1" );

				parser._validateConsumerResponse( parsedResponse );

				expect( parsedResponse ).notToHaveKey( "error" );
			} );
		} );
	}

	private any function _getParser( required any openSamlUtils, required any securityService ) {
		var parser = getMockBox().createMock( object=new samlIdProvider.saml.response.SamlResponseParser(
			  httpPostResponseBindingParser     = getMockBox().createStub()
			, httpRedirectResponseBindingParser = getMockBox().createStub()
			, samlEntityPool                    = getMockBox().createStub()
			, openSamlUtils                     = arguments.openSamlUtils
			, samlResponseSecurityService       = arguments.securityService
		) );

		makePublic( parser, "_validateConsumerResponse", "_validateConsumerResponse" );

		return parser;
	}

	private struct function _getParsedResponse(
		  string inResponseTo = "apendingrequest"
		, string assertionId  = "aassertion1"
	) {
		return {
			  samlXml      = "<saml/>"
			, samlResponse = {
				  inResponseTo = arguments.inResponseTo
				, assertionId  = arguments.assertionId
				, notAfter     = DateAdd( "n", 10, Now() )
			  }
			, issuerEntity = {
				idpRecord = { signing_certificate = "CERT" }
			  }
		};
	}

}
